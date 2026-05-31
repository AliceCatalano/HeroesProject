% =========================================================================
%  Training_OnSet_MovEEG.m
%
%  Mirrors the logic of TE_OnSet_MovEEG.m for Training data.
%
%  KEY FEATURES:
%    - Choose which subject(s) and which level(s) to process at runtime
%      → you can stop mid-way and resume on a different day
%    - Automated onset detection per trial with inline speed plot
%    - MvOn events inserted into EEG immediately (like TE code)
%    - Interactive review: enter a corrected onset time (seconds after Ts)
%      or leave blank to keep the auto result
%    - Saves one .set per subject when you exit the review loop
%    - trialResults saved to workspace as  trialResults_training_<subject>
%
%  WORKFLOW:
%    1. Edit PARAMETERS section (paths, subject list, etc.)
%    2. Run → prompted to select subject and level range
%    3. Detection runs, plots appear for each trial
%    4. Interactive review loop: fix any bad onsets
%    5. Type 0 to exit → EEG saved automatically

clear; clc; close all;

%   Add helpers to path        --
addpath(fullfile(fileparts(mfilename('fullpath')), 'MoCap_helpers'));
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab;

% PARAMETERS  — edit here
basePath          = '/home/acatalano/Desktop/HeroesData';
%done 'LV01','LV05',
allSubjects       = {'LV04','LV06','LV07','LV08', 'LV09','LV10', 'LV11','LV12','LV13', 'LV14', 'LV15', 'LV16', 'LV17','LV18','LV19','LV20'};
numTrialsPerLevel = 10;
numLevels         = 5;   % total number of levels in the experiment

INIT_SPIKE_SEC   = 0.5;  % skip Unity Z-init artifact (first N seconds)
BASELINE_SEC     = 0.5;  % baseline window duration after init spike
MAX_SEARCH_SEC   = 3.0;  % search window end (seconds after trial start)
SPEED_NSIGMA     = 4.0;  % threshold = baseline_mean + N * baseline_std
MIN_SUSTAIN      = 3;    % consecutive samples required above threshold
MOCAP_HZ_DEFAULT = 100;  % fallback MoCap sampling rate

fprintf('\nAvailable subjects:\n');
for k = 1:numel(allSubjects)
    fprintf('  %2d.  %s\n', k, allSubjects{k});
end
subjectIdxList = input('\nEnter subject number(s) to process (e.g. [1 3 5]): ');
subjects = allSubjects(subjectIdxList);

fprintf('\nAvailable levels: 1 – %d\n', numLevels);
levelList = input(sprintf('Enter level(s) to process (e.g. [1 2] or 1:%d for all): ', numLevels));

for j = 1:numel(subjects)

    subject     = subjects{j};
    eegFilePath = fullfile(basePath, subject);

    fprintf('[%s] Starting\n', subject);
    
    %   Load EEG         --
    % Prefer the work-in-progress file so existing MvOn events are kept.
    % Fall back to the original _final.set when starting fresh.
    mvOnFile  = sprintf('%s_train_MvOn.set', subject);
    rawFile   = sprintf('%s_final.set', subject);

    if isfile(fullfile(eegFilePath, mvOnFile))
        fprintf('  Loading existing work file: %s\n', mvOnFile);
        EEG = pop_loadset('filename', mvOnFile, 'filepath', eegFilePath);
    else
        fprintf('  No work file found, loading original: %s\n', rawFile);
        EEG = pop_loadset('filename', rawFile, 'filepath', eegFilePath);
    end
    [ALLEEG, EEG, CURRENTSET] = eeg_store(ALLEEG, EEG, 0);

    % Ts events come from the original event structure — always present
    TsIdx_all = find(strcmp({EEG.event.code}, 'Ts'));
    fprintf('[%s] Found %d Ts events total\n', subject, numel(TsIdx_all));

    %   Build a blank trialResults skeleton (all levels/reps)  ---
    nTotal = numLevels * numTrialsPerLevel;
    blankResults = table( ...
        zeros(nTotal,1), zeros(nTotal,1), ...
        NaN(nTotal,1),   NaN(nTotal,1), ...
        NaN(nTotal,1),   strings(nTotal,1), ...
        false(nTotal,1), ...
        'VariableNames', {'Level','Rep', ...
                          'Ts_latency_samples','Ts_latency_sec', ...
                          'MvOn_delay_sec','WhichHand','DetectionFailed'});
    for lvl = 1:numLevels
        for rep = 1:numTrialsPerLevel
            rowIdx = (lvl-1)*numTrialsPerLevel + rep;
            blankResults.Level(rowIdx) = lvl;
            blankResults.Rep(rowIdx)   = rep;
        end
    end

    %   Load existing trialResults and MERGE (don't overwrite)  --
    saveMatFile = fullfile(eegFilePath, sprintf('%s_trialResults_training.mat', subject));
    if isfile(saveMatFile)
        loaded = load(saveMatFile, 'trialResults');
        trialResults = loaded.trialResults;
        fprintf('  Loaded existing trialResults — previous levels preserved.\n');

        % Make sure the table has all rows (in case numLevels grew)
        for lvl = 1:numLevels
            for rep = 1:numTrialsPerLevel
                rowIdx = (lvl-1)*numTrialsPerLevel + rep;
                if rowIdx > height(trialResults)
                    trialResults(rowIdx,:) = blankResults(rowIdx,:);
                end
            end
        end
    else
        trialResults = blankResults;
    end

    for lvl = levelList

        fprintf('\n--- Level %d ---\n', lvl);

        for rep = 1:numTrialsPerLevel

            rowIdx = (lvl-1)*numTrialsPerLevel + rep;

            % Global trial index across all levels
            globalTrialIdx = (lvl-1)*numTrialsPerLevel + rep;

            if globalTrialIdx > numel(TsIdx_all)
                warning('  No Ts event for Lv%d Rep%d (globalIdx=%d)', lvl, rep, globalTrialIdx);
                trialResults.DetectionFailed(rowIdx) = true;
                continue;
            end

            tsLat = EEG.event(TsIdx_all(globalTrialIdx)).latency;
            trialResults.Ts_latency_samples(rowIdx) = tsLat;
            trialResults.Ts_latency_sec(rowIdx)     = (tsLat - 1) / EEG.srate;

            %   Load MoCap file       -
            mocapFile = fullfile(basePath, subject, 'MocapData', ...
                sprintf('Level%d', lvl), sprintf('motiondata_Rep%d.txt', rep));

            if ~isfile(mocapFile)
                warning('  Missing: %s', mocapFile);
                trialResults.DetectionFailed(rowIdx) = true;
                continue;
            end

            data    = readtable(mocapFile);
            timeVec = mocap_getTimeVec(data, MOCAP_HZ_DEFAULT);
            nSamp   = height(data);

            R = [data.Position_R_X, data.Position_R_Y, data.Position_R_Z];
            L = [data.Position_L_X, data.Position_L_Y, data.Position_L_Z];

            %   Speed        -
            dt = diff(timeVec);
            dt(dt <= 0) = median(dt(dt > 0));
            speed_R = [0; vecnorm(diff(R), 2, 2) ./ dt];
            speed_L = [0; vecnorm(diff(L), 2, 2) ./ dt];

            %   Windows        --
            initEnd   = find(timeVec >= INIT_SPIKE_SEC, 1);
            baseEnd   = find(timeVec >= INIT_SPIKE_SEC + BASELINE_SEC, 1);
            searchEnd = find(timeVec <= MAX_SEARCH_SEC, 1, 'last');
            if isempty(initEnd),   initEnd   = 1;           end
            if isempty(baseEnd),   baseEnd   = initEnd + 1; end
            if isempty(searchEnd), searchEnd = nSamp;        end

            thr_R = mean(speed_R(initEnd:baseEnd)) + SPEED_NSIGMA * std(speed_R(initEnd:baseEnd));
            thr_L = mean(speed_L(initEnd:baseEnd)) + SPEED_NSIGMA * std(speed_L(initEnd:baseEnd));

            %   Detect        
            [onsetTime_R, ~] = mocap_detectOnset(speed_R, timeVec, thr_R, baseEnd, searchEnd, MIN_SUSTAIN);
            [onsetTime_L, ~] = mocap_detectOnset(speed_L, timeVec, thr_L, baseEnd, searchEnd, MIN_SUSTAIN);
            [onsetTime, whichHand] = mocap_pickFirstHand(onsetTime_R, onsetTime_L);

            if ~isnan(onsetTime)
                trialResults.MvOn_delay_sec(rowIdx) = onsetTime;
                trialResults.WhichHand(rowIdx)      = whichHand;
                trialResults.DetectionFailed(rowIdx) = false;
                fprintf('  ✔ Lv%d Rep%d: %s hand at %.3f s\n', lvl, rep, whichHand, onsetTime);
            else
                trialResults.DetectionFailed(rowIdx) = true;
                warning('  ✘ Lv%d Rep%d: no onset within %.1f s', lvl, rep, MAX_SEARCH_SEC);
            end

            %   Plot (mirrors TE style)      
            figure('Name', sprintf('%s  Lv%d Rep%d', subject, lvl, rep));

            subplot(1,2,1)
            plot3(R(:,1), R(:,2), R(:,3), 'r'); hold on;
            plot3(L(:,1), L(:,2), L(:,3), 'b');

            % Ts marker at t=0 (start of file = trial start)
            tsIdxMocap = 1;  % trial file starts at Ts
            plot3(R(tsIdxMocap,1), R(tsIdxMocap,2), R(tsIdxMocap,3), ...
                'ko', 'MarkerSize', 10, 'LineWidth', 2);

            if ~isnan(onsetTime)
                mvIdx = find(timeVec >= onsetTime, 1);
                if strcmp(whichHand, 'Right')
                    plot3(R(mvIdx,1), R(mvIdx,2), R(mvIdx,3), ...
                        'go', 'MarkerSize', 10, 'LineWidth', 2);
                else
                    plot3(L(mvIdx,1), L(mvIdx,2), L(mvIdx,3), ...
                        'go', 'MarkerSize', 10, 'LineWidth', 2);
                end
            end

            grid on; rotate3d on;
            xlabel('X'); ylabel('Y'); zlabel('Z');
            legend('Right hand','Left hand','Ts','MvOn','Location','best');
            title(sprintf('3D trajectory  Lv%d Rep%d', lvl, rep));

            subplot(1,2,2)
            plot(timeVec, speed_R, 'r'); hold on;
            plot(timeVec, speed_L, 'b');
            yline(thr_R, 'r--');
            yline(thr_L, 'b--');
            xline(0, 'k', 'Ts');
            if ~isnan(onsetTime)
                xline(onsetTime, 'g', 'MvOn');
            end
            xlabel('Time (s)'); ylabel('Speed');
            legend('Right speed','Left speed','Location','best');
            title('Velocity and detection threshold');
            grid on;
            drawnow;

            %   Insert MvOn into EEG      
            if ~isnan(onsetTime)
                newEv          = EEG.event(TsIdx_all(globalTrialIdx));
                newEv.type     = 'MvOn';
                newEv.code     = 'MvOn';
                newEv.latency  = tsLat + onsetTime * EEG.srate;
                newEv.duration = 0;
                EEG.event(end+1) = newEv; %#ok<AGROW>
            end

        end % rep loop
    end % level loop

    %   Sort EEG events        --
    [~, sortIdx] = sort([EEG.event.latency]);
    EEG.event    = EEG.event(sortIdx);
    EEG          = eeg_checkset(EEG);

    % =====================================================================
    %  INTERACTIVE REVIEW LOOP  (mirrors TE code exactly)
    % =====================================================================
    fprintf('\n=== Interactive Review [%s] ===\n', subject);
    fprintf('  Enter Shape=Level, Acq=Rep to correct an onset.\n');
    fprintf('  Leave "New onset" blank to keep auto result.\n');
    fprintf('  Enter Level = 0 to exit and save.\n\n');

    while true

        lvlToPlot = input('Level to review (0 = exit & save): ');
        if lvlToPlot == 0, break; end
        repToPlot = input('Rep to review: ');

        rowMask = trialResults.Level == lvlToPlot & trialResults.Rep == repToPlot;

        if ~any(rowMask)
            fprintf('  No row found for Lv%d Rep%d.\n', lvlToPlot, repToPlot);
            continue;
        end

        newOnset = input('New onset (seconds after Ts, blank = keep auto): ');

        if isempty(newOnset)
            fprintf('  No correction applied.\n');
            continue;
        end

        % Update trialResults
        trialResults.MvOn_delay_sec(rowMask) = newOnset;
        trialResults.DetectionFailed(rowMask) = false;

        % Find global trial index
        lvl = lvlToPlot; rep = repToPlot;
        globalTrialIdx = (lvl-1)*numTrialsPerLevel + rep;

        if globalTrialIdx > numel(TsIdx_all)
            fprintf('  Cannot find Ts event for this trial.\n');
            continue;
        end

        tsLat = EEG.event(TsIdx_all(globalTrialIdx)).latency;

        % Remove existing MvOn for this Ts (within 10 s window)
        mvEvIdx = find(strcmp({EEG.event.type}, 'MvOn'));
        for k = mvEvIdx
            if abs(EEG.event(k).latency - tsLat) < EEG.srate * 10
                EEG.event(k) = [];
                break;
            end
        end

        % Re-find TsIdx_all after potential deletion
        TsIdx_all = find(strcmp({EEG.event.code}, 'Ts'));

        % Insert corrected MvOn
        newEv          = EEG.event(TsIdx_all(globalTrialIdx));
        newEv.type     = 'MvOn';
        newEv.code     = 'MvOn';
        newEv.latency  = tsLat + newOnset * EEG.srate;
        newEv.duration = 0;
        EEG.event(end+1) = newEv;

        % Re-sort
        [~, sortIdx] = sort([EEG.event.latency]);
        EEG.event    = EEG.event(sortIdx);
        EEG          = eeg_checkset(EEG);

        % Re-find TsIdx_all for future iterations
        TsIdx_all = find(strcmp({EEG.event.code}, 'Ts'));

        fprintf('  ✔ Corrected event inserted: Lv%d Rep%d → %.3f s\n', lvl, rep, newOnset);

    end % review loop

    %   Save EEG  
    saveName = sprintf('%s_train_MvOn.set', subject);
    pop_saveset(EEG, 'filename', saveName, 'filepath', eegFilePath);
    fprintf('\nSaved EEG: %s\n', fullfile(eegFilePath, saveName));

    %   Save trialResults to .mat (for resuming later)
    save(saveMatFile, 'trialResults');
    fprintf('Saved trialResults: %s\n', saveMatFile);

    %   Save to workspace        
    assignin('base', sprintf('trialResults_training_%s', subject), trialResults);
    fprintf('[%s] Done.\n\n', subject);

end % subject loop