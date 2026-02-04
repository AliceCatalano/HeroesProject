clear; clc; close all
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab;
basePath = '/home/acatalano/Desktop/HeroesData';
subjects = {'LV05'};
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

%% --- Visualization: Plot 3D movement for a selected Level and Repetition ---
fprintf('\n=== 3D Movement Visualization ===\n');

% Ask for user input (or set manually)
lvlToPlot = input('Enter Level number to plot: ');
repToPlot = input('Enter Repetition number to plot: ');

% Build mocap file path
mocapFile = fullfile(basePath, subject, 'MocapData', ...
    sprintf('Level%d', lvlToPlot), ...
    sprintf('motiondata_Rep%d.txt', repToPlot));

if ~isfile(mocapFile)
    error('File not found: %s', mocapFile);
end

% Load motion capture data
data = readtable(mocapFile);

% Extract coordinates
R_X = data.Position_R_X; R_Y = data.Position_R_Y; R_Z = data.Position_R_Z;
L_X = data.Position_L_X; L_Y = data.Position_L_Y; L_Z = data.Position_L_Z;

% --- (Re-use movement detection logic for this specific trial) ---
windowSize = 10;
movementThreshold = 0.01;
stabilityWindow = 15;
stabilityThresh = 0.002;

% Detect stabilization (reuse same logic)
spikeEnd_R = find(movstd(R_Z, stabilityWindow) < stabilityThresh, 1);
spikeEnd_L = find(movstd(L_Z, stabilityWindow) < stabilityThresh, 1);
if isempty(spikeEnd_R), spikeEnd_R = stabilityWindow; end
if isempty(spikeEnd_L), spikeEnd_L = stabilityWindow; end

% Detect movement onset
onsetTime_R = NaN; onsetTime_L = NaN;
for t = spikeEnd_R:(length(R_X) - windowSize)
    R_X_change = R_X(t+windowSize) - R_X(t);
    R_Y_change = R_Y(t+windowSize) - R_Y(t);
    R_Z_change = abs(R_Z(t+windowSize) - R_Z(t));
    if (R_X_change < -movementThreshold) && ...
       (R_Y_change > movementThreshold) && ...
       (R_Z_change > movementThreshold)
        if any(strcmp(data.Properties.VariableNames, 'CumulativeTimeDifferenceInSeconds'))
            onsetTime_R = data.CumulativeTimeDifferenceInSeconds(t);
        else
            onsetTime_R = (t - 1) / 100; % default 100 Hz
        end
        onsetIdx_R = t;
        break;
    end
end

for t = spikeEnd_L:(length(L_X) - windowSize)
    L_X_change = L_X(t+windowSize) - L_X(t);
    L_Y_change = L_Y(t+windowSize) - L_Y(t);
    L_Z_change = abs(L_Z(t+windowSize) - L_Z(t));
    if (L_X_change < -movementThreshold) && ...
       (L_Y_change > movementThreshold) && ...
       (L_Z_change > movementThreshold)
        if any(strcmp(data.Properties.VariableNames, 'CumulativeTimeDifferenceInSeconds'))
            onsetTime_L = data.CumulativeTimeDifferenceInSeconds(t);
        else
            onsetTime_L = (t - 1) / 100;
        end
        onsetIdx_L = t;
        break;
    end
end

% % Decide which onset to use
% if ~isnan(onsetTime_R) && (isnan(onsetTime_L) || onsetTime_R < onsetTime_L)
%     onsetTime = onsetTime_R;
%     onsetIdx = onsetIdx_R;
%     whichHand = 'Right';
% elseif ~isnan(onsetTime_L)
%     onsetTime = onsetTime_L;
%     onsetIdx = onsetIdx_L;
%     whichHand = 'Left';
% else
%     warning('No movement onset detected for this trial.');
%     onsetIdx = [];
%     whichHand = 'None';
% end

% --- 3D Plot ---
figure('Color', 'w', 'Name', sprintf('Level %d Rep %d - 3D Movement', lvlToPlot, repToPlot));
hold on; grid on; axis equal;
plot3(R_X, R_Y, R_Z, 'r-', 'LineWidth', 1.2);
plot3(L_X, L_Y, L_Z, 'b-', 'LineWidth', 1.2);

% Mark movement onset point
if ~isnan(onsetIdx_R)
    plot3(R_X(onsetIdx_R), R_Y(onsetIdx_R), R_Z(onsetIdx_R), ...
        'ro', 'MarkerSize', 5, 'MarkerFaceColor', 'r');
end
if ~isnan(onsetIdx_L)
    plot3(L_X(onsetIdx_L), L_Y(onsetIdx_L), L_Z(onsetIdx_L), ...
        'bo', 'MarkerSize', 5, 'MarkerFaceColor', 'b');
end

% Add text labels for onset times
if ~isnan(onsetIdx_R)
    text(R_X(onsetIdx_R), R_Y(onsetIdx_R), R_Z(onsetIdx_R), ...
        sprintf('  Right (%.3fs)', onsetTime_R), 'Color', 'r', 'FontSize', 10);
end
if ~isnan(onsetIdx_L)
    text(L_X(onsetIdx_L), L_Y(onsetIdx_L), L_Z(onsetIdx_L), ...
        sprintf('  Left (%.3fs)', onsetTime_L), 'Color', 'b', 'FontSize', 10);
end

title(sprintf('3D Movement - Level %d Rep %d', lvlToPlot, repToPlot), 'FontSize', 12);
xlabel('X position'); ylabel('Y position'); zlabel('Z position');
legend({'Right Hand', 'Left Hand'}, 'Location', 'best');
view(45, 25);
hold off;
%%
newPointsCallback(data, R_X, R_Y, R_Z, L_X, L_Y, L_Z);

% --- Callback function for "New Points" ---
function newPointsCallback(data, R_X, R_Y, R_Z, L_X, L_Y, L_Z)
    prompt = { ...
        'New Left  [x y z] (blank = keep same):', ...
        'New Right [x y z] (blank = keep same):'};
    answer = inputdlg(prompt, 'Insert New Starting Points', [1 60]);

    if isempty(answer)
        return; % cancelled
    end

    hold on; % ensure you can plot over existing figure

    % Update left hand point
    if ~isempty(answer{1})
        newL = str2num(answer{1}); %#ok<ST2NM>
        if numel(newL)==3
            [~, newIdxL] = min(vecnorm([L_X L_Y L_Z] - newL, 2, 2));
            fprintf('→ New Left onset: sample %d  (%.3f s)\n', ...
                newIdxL, data.CumulativeTimeDifferenceInSeconds(newIdxL));
            plot3(L_X(newIdxL), L_Y(newIdxL), L_Z(newIdxL), ...
                'bp','MarkerFaceColor','b','MarkerSize',10);
        end
    end

    % Update right hand point
    if ~isempty(answer{2})
        newR = str2num(answer{2}); %#ok<ST2NM>
        if numel(newR)==3
            [~, newIdxR] = min(vecnorm([R_X R_Y R_Z] - newR, 2, 2));
            fprintf('→ New Right onset: sample %d  (%.3f s)\n', ...
                newIdxR, data.CumulativeTimeDifferenceInSeconds(newIdxR));
            plot3(R_X(newIdxR), R_Y(newIdxR), R_Z(newIdxR), ...
                'rp','MarkerFaceColor','r','MarkerSize',10);
        end
    end

    drawnow;
end
