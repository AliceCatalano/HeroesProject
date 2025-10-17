clear;
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab;
basePath = '/home/acatalano/Desktop/HeroesData';
subjects = {'LV01'};
max_trials = 50;
nSubjects = numel(subjects);
numTrialsPerLevel = 10;
numLevels = 1;

for j = 1:nSubjects
    subject = subjects{j};
    eegFilePath = fullfile(basePath, subject);
    datasetFilename = [subject '_final.set'];
    EEG = pop_loadset('filename', datasetFilename, 'filepath', eegFilePath);
    [ALLEEG, EEG, CURRENTSET] = eeg_store(ALLEEG, EEG, 0);
    
    fprintf('--- Inserting MvOn events ---\n');
    TsIdx = find(strcmp({EEG.event.code}, 'Ts'));
    fprintf('Found %d Ts events\n', numel(TsIdx));
    
    failedTrials = [];
    
    for i = 1:numel(TsIdx)
        lvl = ceil(i / numTrialsPerLevel);
        rep = mod(i-1, numTrialsPerLevel) + 1;
        mocapFile = fullfile(basePath, subject, 'MocapData', ...
            sprintf('Level%d', lvl), ...
            sprintf('motiondata_Rep%d.txt', rep));
        
        if ~isfile(mocapFile)
            warning('Missing file: %s', mocapFile);
            continue;
        end
        
        % --- Load motion capture data ---
        data = readtable(mocapFile);
        
        % Extract position data for both hands
        R_X = data.Position_R_X;
        R_Y = data.Position_R_Y;
        R_Z = data.Position_R_Z;
        L_X = data.Position_L_X;
        L_Y = data.Position_L_Y;
        L_Z = data.Position_L_Z;
        
        % --- Detect movement onset ---
        % Parameters for detection
        windowSize = 10;  % samples to compute trend (larger for stability)
        movementThreshold = 0.01;  % threshold for detecting actual movement
        
        onsetTime = NaN;
        whichHand = '';
        
        % First, find when Z stabilizes (end of initialization)
        % The initialization shows Z changing rapidly from -18 to -36
        % After stabilization, Z stays around -36.58 to -36.59
        
        spikeEnd_R = NaN;
        spikeEnd_L = NaN;
        
        % Look for when Z stabilizes (small changes)
        stabilityWindow = 15;  % window to check for stability
        stabilityThresh = 0.002;  % max change for "stable"
        
        for t = stabilityWindow:(length(R_Z) - windowSize)
            R_Z_std = std(R_Z(t-stabilityWindow+1:t));
            if R_Z_std < stabilityThresh && isnan(spikeEnd_R)
                spikeEnd_R = t;
                break;
            end
        end
        
        for t = stabilityWindow:(length(L_Z) - windowSize)
            L_Z_std = std(L_Z(t-stabilityWindow+1:t));
            if L_Z_std < stabilityThresh && isnan(spikeEnd_L)
                spikeEnd_L = t;
                break;
            end
        end
        
        % Set defaults if spike end not detected
        if isnan(spikeEnd_R)
            spikeEnd_R = stabilityWindow;
        end
        if isnan(spikeEnd_L)
            spikeEnd_L = stabilityWindow;
        end
        
        fprintf('  Right hand stabilized at sample %d, Left hand at sample %d\n', ...
            spikeEnd_R, spikeEnd_L);
        
        % Search for RIGHT hand movement onset
        % Movement: X decreasing (more negative), Y increasing, Z changing significantly
        onsetTime_R = NaN;
        for t = spikeEnd_R:(length(R_X) - windowSize)
            % Compute position changes over window
            R_X_change = R_X(t+windowSize) - R_X(t);  % should be negative
            R_Y_change = R_Y(t+windowSize) - R_Y(t);  % should be positive
            R_Z_change = abs(R_Z(t+windowSize) - R_Z(t));  % should show movement
            
            % Check if movement pattern is detected
            if (R_X_change < -movementThreshold) && ...
               (R_Y_change > movementThreshold) && ...
               (R_Z_change > movementThreshold)
                
                if height(data) > 1 && istable(data) && any(strcmp(data.Properties.VariableNames, 'CumulativeTimeDifferenceInSeconds'))
                    onsetTime_R = data.CumulativeTimeDifferenceInSeconds(t);
                else
                    samplingRate = 100;  % default
                    onsetTime_R = (t - 1) / samplingRate;
                end
                fprintf('  Right hand: X_change=%.4f, Y_change=%.4f, Z_change=%.4f at sample %d\n', ...
                    R_X_change, R_Y_change, R_Z_change, t);
                break;
            end
        end
        
        % Search for LEFT hand movement onset
        onsetTime_L = NaN;
        for t = spikeEnd_L:(length(L_X) - windowSize)
            % Compute position changes over window
            L_X_change = L_X(t+windowSize) - L_X(t);  % should be negative
            L_Y_change = L_Y(t+windowSize) - L_Y(t);  % should be positive
            L_Z_change = abs(L_Z(t+windowSize) - L_Z(t));  % should show movement
            
            % Check if movement pattern is detected
            if (L_X_change < -movementThreshold) && ...
               (L_Y_change > movementThreshold) && ...
               (L_Z_change > movementThreshold)
                
                if height(data) > 1 && istable(data) && any(strcmp(data.Properties.VariableNames, 'CumulativeTimeDifferenceInSeconds'))
                    onsetTime_L = data.CumulativeTimeDifferenceInSeconds(t);
                else
                    samplingRate = 100;  % default
                    onsetTime_L = (t - 1) / samplingRate;
                end
                fprintf('  Left hand: X_change=%.4f, Y_change=%.4f, Z_change=%.4f at sample %d\n', ...
                    L_X_change, L_Y_change, L_Z_change, t);
                break;
            end
        end
        
        % Use whichever hand moved first
        if ~isnan(onsetTime_R) && ~isnan(onsetTime_L)
            if onsetTime_R < onsetTime_L
                onsetTime = onsetTime_R;
                whichHand = 'Right';
            else
                onsetTime = onsetTime_L;
                whichHand = 'Left';
            end
        elseif ~isnan(onsetTime_R)
            onsetTime = onsetTime_R;
            whichHand = 'Right';
        elseif ~isnan(onsetTime_L)
            onsetTime = onsetTime_L;
            whichHand = 'Left';
        end
        
        % Check if detection succeeded
        if ~isnan(onsetTime)
            fprintf('✓ Lv%d Rep%d: %s hand movement onset at %.3f s\n', ...
                lvl, rep, whichHand, onsetTime);
        else
            warning('Failed to detect movement onset for Lv%d Rep%d', lvl, rep);
            failedTrials = [failedTrials; lvl, rep]; %#ok<AGROW>
            continue;
        end
        
        % --- Insert event into EEG ---
        % newEvent = EEG.event(TsIdx(i));
        % newEvent.type = 'MvOn';
        % newEvent.code = 'MvOn';
        % newEvent.latency = EEG.event(TsIdx(i)).latency + onsetTime * EEG.srate;
        % newEvent.duration = 0;
        % 
        % if isfield(newEvent, 'urevent')
        %     newEvent.urevent = length(EEG.urevent) + 1;
        % end
        % 
        % EEG.event(end+1) = newEvent; %#ok<AGROW>  
    end
    
    % Sort events by latency
    % [~, sortIdx] = sort([EEG.event.latency]);
    % EEG.event = EEG.event(sortIdx);
    
    % Display failed trials summary
    if ~isempty(failedTrials)
        fprintf('\n--- Failed Detections ---\n');
        fprintf('Level %d, Rep %d\n', failedTrials');
    end
    
    % Save updated EEG dataset
    % EEG = eeg_checkset(EEG);
    % EEG = pop_saveset(EEG, 'filename', [subject '_with_MvOn.set'], ...
    %     'filepath', eegFilePath);
    % fprintf('Saved: %s\n', [subject '_with_MvOn.set']);
end