addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab;
basePath = '/home/acatalano/Desktop/HeroesData';
%subjects = {'LV01','LV04','LV05', 'LV06', 'LV07', 'LV08', 'LV09', 'LV10', 'LV11', 'LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV17', 'LV18', 'LV19', 'LV20'};

subjects = {'LV01'};
max_trials = 50;
nSubjects = numel(subjects);
numTrialsPerLevel = 10;
numLevels = 5;

for j = 1:nSubjects
    subject = subjects{j};
    eegFilePath = fullfile(basePath, subject);
    datasetFilename = [subject '_final.set'];

    EEG = pop_loadset('filename', datasetFilename, 'filepath', eegFilePath);
    [ALLEEG, EEG, CURRENTSET] = eeg_store(ALLEEG, EEG, 0);
    %% --- Parameters ---
   
    fprintf('--- Inserting MvOn events ---\n');
    TsIdx = find(strcmp({EEG.event.code}, 'Ts'));
    fprintf('Found %d Ts events\n', numel(TsIdx));
    
    % Track failed detections for retry
    failedTrials = [];
    
    %% First pass: Your original detection method
    for i = 1  %:numel(TsIdx)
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
        
        startIndxR = find(abs(data.Position_R_Z)> 36, 1, 'first');
        %startIndxL = find(abs(data.Position_L_Z)> 36, 1, 'first');
        
        posCols = {'Position_R_Z','Position_L_Z'};
        pos = mean(table2array(data(startIndxR:end, posCols)), 2);
        t = data.CumulativeTimeDifferenceInSeconds(startIndxR:end);
       
        % --- Baseline: first 150 ms (stationary) ---
        baselineIdx = t < (t(1)+0.15);
                
        % Candidate indices: high accel followed by high velocity
        dropIdx = find(abs(data.Position_R_Z)<37, 1, 'last');
        
        % Fallback: use simple velocity rise if no strong accel peak
        % if isempty(dropIdx)
        %     dropIdx = find(abs(vel) > velThresh, 1, 'first');
        % end
        % 
        if isempty(dropIdx)
            fprintf('⚠ No movement onset detected (Lv%d Rep%d) - will retry\n', lvl, rep);
            failedTrials(end+1).idx = i; %#ok<AGROW>
            failedTrials(end).lvl = lvl;
            failedTrials(end).rep = rep;
            failedTrials(end).mocapFile = mocapFile;
            continue;
        end
        
        onsetTime = t(dropIdx);
        
        % --- Insert event into EEG ---
        % Copy structure from existing event to ensure field compatibility
        newEvent = EEG.event(TsIdx(i));
        newEvent.type = 'MvOn';
        newEvent.code = 'MvOn';
        newEvent.latency = EEG.event(TsIdx(i)).latency + onsetTime * EEG.srate;
        newEvent.duration = 0;
        if isfield(newEvent, 'urevent')
            newEvent.urevent = length(EEG.urevent) + 1;
        end
        EEG.event(end+1) = newEvent; %#ok<AGROW>
        
        fprintf('✓ Lv%d Rep%d: drop detected at %.3f s\n', lvl, rep, onsetTime);
    end
    
    %% Second pass: Enhanced detection for failed trials only
    if ~isempty(failedTrials)
        fprintf('\n--- Retrying %d failed detections with relaxed thresholds ---\n', length(failedTrials));
        
        for ft = failedTrials
            i = ft.idx;
            lvl = ft.lvl;
            rep = ft.rep;
            
            % Reload data
            data = readtable(ft.mocapFile);
            posCols = {'Position_R_Z','Position_L_Z'};
            pos = mean(table2array(data(:, posCols)), 2);
            t = data.CumulativeTimeDifferenceInSeconds;
            
            dt = mean(diff(t));
            pos_filt = movmean(pos, 5);
            vel = gradient(pos_filt, dt);
            acc = gradient(vel, dt);
            
            baselineIdx = t < 0.15;
            vBaseMean = mean(abs(vel(baselineIdx)));
            vBaseSD = std(abs(vel(baselineIdx)));
            aBaseSD = std(acc(baselineIdx));
            
            % --- Strategy 1: Lower velocity threshold ---
            velThresh_low = vBaseMean + 1*vBaseSD;  % Lower from 2SD to 1SD
            dropIdx = find(abs(vel) > velThresh_low, 1, 'first');
            
            if isempty(dropIdx)
                % --- Strategy 2: Position deviation from baseline ---
                posBaseline = mean(pos(baselineIdx));
                posDeviation = abs(pos - posBaseline);
                posThresh = 2 * std(pos(baselineIdx));
                dropIdx = find(posDeviation > posThresh, 1, 'first');
            end
            
            if isempty(dropIdx)
                % --- Strategy 3: Any velocity above baseline mean ---
                velThresh_minimal = vBaseMean + 0.5*vBaseSD;
                dropIdx = find(abs(vel) > velThresh_minimal, 1, 'first');
            end
            
            if ~isempty(dropIdx)
                onsetTime = t(dropIdx);
                
                % Insert event into EEG - copy structure from existing event
                newEvent = EEG.event(TsIdx(i));
                newEvent.type = 'MvOn';
                newEvent.code = 'MvOn';
                newEvent.latency = EEG.event(TsIdx(i)).latency + onsetTime * EEG.srate;
                newEvent.duration = 0;
                if isfield(newEvent, 'urevent')
                    newEvent.urevent = length(EEG.urevent) + 1;
                end
                EEG.event(end+1) = newEvent; %#ok<AGROW>
                fprintf('✓ Lv%d Rep%d: drop detected at %.3f s (retry succeeded)\n', lvl, rep, onsetTime);
            else
                fprintf('✗ Lv%d Rep%d: FAILED - consider manual inspection\n', lvl, rep);
                % Optionally plot for visual inspection
                plotForManualInspection(pos, vel, acc, t, baselineIdx, lvl, rep);
            end
        end
    end
    
    % Sort events by latency
    [~, idx] = sort([EEG.event.latency]);
    EEG.event = EEG.event(idx);
    %newEEG = pop_saveset( EEG, 'filename', [subject, '_eventOnSet.set'], 'filepath', eegFilePath);
    eeglab redraw;
    % Verify MvOn events were added
    MvOnCount = sum(strcmp({EEG.event.type}, 'MvOn'));
    fprintf('\n--- MvOn events added successfully ---\n');
    fprintf('Total MvOn events in EEG.event: %d\n', MvOnCount);
    
    % Show sample of MvOn events
    if MvOnCount > 0
        MvOnIdx = find(strcmp({EEG.event.type}, 'MvOn'));
        fprintf('\nSample MvOn events (first 3):\n');
        for i = 1:min(3, length(MvOnIdx))
            fprintf('  Event %d: type=%s, latency=%.2f, code=%s\n', ...
                MvOnIdx(i), EEG.event(MvOnIdx(i)).type, ...
                EEG.event(MvOnIdx(i)).latency, EEG.event(MvOnIdx(i)).code);
        end
    else
        warning('No MvOn events were added to EEG.event!');
    end
end

%% Helper function for manual inspection of difficult cases
function plotForManualInspection(pos, vel, acc, t, baselineIdx, lvl, rep)
    figure('Name', sprintf('Manual Review: Level %d Rep %d', lvl, rep));
    
    subplot(3,1,1);
    plot(t, pos, 'b-', 'LineWidth', 1.5); 
    hold on;
    xline(0.15, 'r--', 'Baseline End');
    grid on;
    title(sprintf('Position - Level %d Rep %d', lvl, rep));
    xlabel('Time (s)'); ylabel('Position (mean Z)');
    
    subplot(3,1,2);
    plot(t, abs(vel), 'b-', 'LineWidth', 1.5);
    hold on;
    vBaseMean = mean(abs(vel(baselineIdx)));
    vBaseSD = std(abs(vel(baselineIdx)));
    yline(vBaseMean + 2*vBaseSD, 'r-', '2SD');
    yline(vBaseMean + 1*vBaseSD, 'g--', '1SD');
    yline(vBaseMean + 0.5*vBaseSD, 'm:', '0.5SD');
    xline(0.15, 'r--', 'Baseline End');
    grid on;
    title('Absolute Velocity');
    xlabel('Time (s)'); ylabel('|Velocity|');
    legend('Velocity', '2SD Thresh', '1SD Thresh', '0.5SD Thresh', 'Location', 'best');
    
    subplot(3,1,3);
    plot(t, acc, 'b-', 'LineWidth', 1.5);
    hold on;
    xline(0.15, 'r--', 'Baseline End');
    grid on;
    title('Acceleration');
    xlabel('Time (s)'); ylabel('Acceleration');
    
    fprintf('\n>>> Inspect the plot for Level %d Rep %d\n', lvl, rep);
    fprintf('    Look for when the forceps start moving (velocity increases)\n');
end