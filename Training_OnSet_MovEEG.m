% =========================================================================
%  Training_movementOnSet_v4.m
%
%  Requires:  MoCap_helpers.m  (must be in the same folder or on MATLAB path)
%
%  WORKFLOW:
%    1. Runs automated onset detection across all trials → trialResults table
%    2. Shows summary bar chart (delay per trial)
%    3. Enters an interactive review loop:
%         - Enter a Level + Rep to inspect
%         - 3D plot opens with rotate3d ON  → spin freely with the mouse
%         - Optional: enter corrected 3D coordinate to update the onset marker
%         - Loop until you type 0 to exit
% =========================================================================

clear; clc; close all;

% ---- Add helpers folder to path -----------------------------------------
% All mocap_* functions live in the MoCap_helpers subfolder.
addpath(fullfile(fileparts(mfilename('fullpath')), 'MoCap_helpers'));

addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab;

% =========================================================================
%  PARAMETERS  — edit here
% =========================================================================
basePath          = '/home/acatalano/Desktop/HeroesData';
subjects          = {'LV05'};
numTrialsPerLevel = 10;

INIT_SPIKE_SEC   = 0.5;   % skip Unity Z-init artifact (first N seconds)
BASELINE_SEC     = 0.5;   % baseline window duration after spike
MAX_SEARCH_SEC   = 3.0;   % search window end (seconds after trial start)
SPEED_NSIGMA     = 4.0;   % threshold = baseline_mean + N * baseline_std
MIN_SUSTAIN      = 3;     % consecutive samples required above threshold
MOCAP_HZ_DEFAULT = 100;   % fallback sampling rate

% =========================================================================
%  DETECTION LOOP
% =========================================================================
for j = 1:numel(subjects)

    subject     = subjects{j};
    eegFilePath = fullfile(basePath, subject);

    EEG = pop_loadset('filename', [subject '_final.set'], 'filepath', eegFilePath);
    [ALLEEG, EEG, CURRENTSET] = eeg_store(ALLEEG, EEG, 0);

    TsIdx   = find(strcmp({EEG.event.code}, 'Ts'));
    nTrials = numel(TsIdx);
    fprintf('\n[%s] Found %d Ts events\n', subject, nTrials);

    trialResults = table( ...
        zeros(nTrials,1), zeros(nTrials,1), ...
        NaN(nTrials,1),   NaN(nTrials,1), ...
        NaN(nTrials,1),   strings(nTrials,1), ...
        false(nTrials,1), ...
        'VariableNames', {'Level','Rep', ...
                          'Ts_latency_samples','Ts_latency_sec', ...
                          'MvOn_delay_sec','WhichHand','DetectionFailed'});

    for i = 1:nTrials

        lvl = ceil(i / numTrialsPerLevel);
        rep = mod(i-1, numTrialsPerLevel) + 1;

        trialResults.Level(i) = lvl;
        trialResults.Rep(i)   = rep;

        tsLat = EEG.event(TsIdx(i)).latency;
        trialResults.Ts_latency_samples(i) = tsLat;
        trialResults.Ts_latency_sec(i)     = (tsLat - 1) / EEG.srate;

        mocapFile = fullfile(basePath, subject, 'MocapData', ...
            sprintf('Level%d', lvl), sprintf('motiondata_Rep%d.txt', rep));

        if ~isfile(mocapFile)
            warning('Missing: %s', mocapFile);
            trialResults.DetectionFailed(i) = true;
            continue;
        end

        data    = readtable(mocapFile);
        timeVec = mocap_getTimeVec(data, MOCAP_HZ_DEFAULT);
        nSamp   = height(data);

        R = [data.Position_R_X, data.Position_R_Y, data.Position_R_Z];
        L = [data.Position_L_X, data.Position_L_Y, data.Position_L_Z];

        dt      = diff(timeVec);
        dt(dt <= 0) = median(dt(dt > 0));
        speed_R = [0; vecnorm(diff(R), 2, 2) ./ dt];
        speed_L = [0; vecnorm(diff(L), 2, 2) ./ dt];

        initEnd   = find(timeVec >= INIT_SPIKE_SEC, 1);
        baseEnd   = find(timeVec >= INIT_SPIKE_SEC + BASELINE_SEC, 1);
        searchEnd = find(timeVec <= MAX_SEARCH_SEC, 1, 'last');
        if isempty(initEnd),   initEnd   = 1;          end
        if isempty(baseEnd),   baseEnd   = initEnd + 1; end
        if isempty(searchEnd), searchEnd = nSamp;       end

        thr_R = mean(speed_R(initEnd:baseEnd)) + SPEED_NSIGMA * std(speed_R(initEnd:baseEnd));
        thr_L = mean(speed_L(initEnd:baseEnd)) + SPEED_NSIGMA * std(speed_L(initEnd:baseEnd));

        [onsetTime_R, ~] = mocap_detectOnset(speed_R, timeVec, thr_R, baseEnd, searchEnd, MIN_SUSTAIN);
        [onsetTime_L, ~] = mocap_detectOnset(speed_L, timeVec, thr_L, baseEnd, searchEnd, MIN_SUSTAIN);
        [onsetTime, whichHand] = mocap_pickFirstHand(onsetTime_R, onsetTime_L);

        if ~isnan(onsetTime)
            trialResults.MvOn_delay_sec(i) = onsetTime;
            trialResults.WhichHand(i)      = whichHand;
            fprintf('  ✔ Lv%d Rep%d: %s hand at %.3f s\n', lvl, rep, whichHand, onsetTime);
        else
            trialResults.DetectionFailed(i) = true;
            warning('  ✘ Lv%d Rep%d: no onset within %.1f s', lvl, rep, MAX_SEARCH_SEC);
        end

        % =================================================================
        %  INSERT MvOn INTO EEG  (uncomment when validated)
        % =================================================================
        % if ~isnan(onsetTime)
        %     newEv          = EEG.event(TsIdx(i));
        %     newEv.type     = 'MvOn';
        %     newEv.code     = 'MvOn';
        %     newEv.latency  = tsLat + onsetTime * EEG.srate;
        %     newEv.duration = 0;
        %     if isfield(newEv, 'urevent')
        %         newEv.urevent = length(EEG.urevent) + 1;
        %     end
        %     EEG.event(end+1) = newEv; %#ok<AGROW>
        % end

    end  % trial loop

    % ---- Console summary + plot -----------------------------------------
    fprintf('\n--- Results [%s] ---\n', subject);
    disp(trialResults);
    nOk = sum(~trialResults.DetectionFailed);
    fprintf('Detection rate: %d/%d (%.0f%%)\n\n', nOk, nTrials, 100*nOk/nTrials);

    mocap_delaySummary(trialResults, subject, 'Training', 'Level', 'Rep');

    % =========================================================================
    %  INTERACTIVE REVIEW LOOP
    %  Type the Level and Rep you want to inspect.
    %  Rotate the 3D plot freely with the mouse (rotate3d is on).
    %  Enter a corrected 3D coordinate in the dialog, or leave blank to skip.
    %  Type 0 for Level to exit the loop.
    % =========================================================================
    fprintf('\n=== Interactive Review (Training) ===\n');
    fprintf('  Tip: after the 3D plot opens, drag to rotate before correcting.\n');
    fprintf('  Type Level = 0 to exit.\n\n');

    while true

        lvlToPlot = input('Level to review (0 = done): ');
        if lvlToPlot == 0, break; end
        repToPlot = input('Rep to review: ');

        mocapFile = fullfile(basePath, subject, 'MocapData', ...
            sprintf('Level%d', lvlToPlot), ...
            sprintf('motiondata_Rep%d.txt', repToPlot));

        if ~isfile(mocapFile)
            fprintf('  File not found: %s\n', mocapFile);
            continue;
        end

        % Load and recompute for this trial
        data    = readtable(mocapFile);
        timeVec = mocap_getTimeVec(data, MOCAP_HZ_DEFAULT);
        nSamp   = height(data);

        R = [data.Position_R_X, data.Position_R_Y, data.Position_R_Z];
        L = [data.Position_L_X, data.Position_L_Y, data.Position_L_Z];

        dt      = diff(timeVec);
        dt(dt <= 0) = median(dt(dt > 0));
        speed_R = [0; vecnorm(diff(R), 2, 2) ./ dt];
        speed_L = [0; vecnorm(diff(L), 2, 2) ./ dt];

        initEnd   = find(timeVec >= INIT_SPIKE_SEC, 1);
        baseEnd   = find(timeVec >= INIT_SPIKE_SEC + BASELINE_SEC, 1);
        searchEnd = find(timeVec <= MAX_SEARCH_SEC, 1, 'last');
        if isempty(initEnd),   initEnd   = 1;          end
        if isempty(baseEnd),   baseEnd   = initEnd + 1; end
        if isempty(searchEnd), searchEnd = nSamp;       end

        thr_R = mean(speed_R(initEnd:baseEnd)) + SPEED_NSIGMA * std(speed_R(initEnd:baseEnd));
        thr_L = mean(speed_L(initEnd:baseEnd)) + SPEED_NSIGMA * std(speed_L(initEnd:baseEnd));

        [onsetTime_R, onsetIdx_R] = mocap_detectOnset(speed_R, timeVec, thr_R, baseEnd, searchEnd, MIN_SUSTAIN);
        [onsetTime_L, onsetIdx_L] = mocap_detectOnset(speed_L, timeVec, thr_L, baseEnd, searchEnd, MIN_SUSTAIN);

        label = sprintf('Training  Lv%d Rep%d', lvlToPlot, repToPlot);
        fig3d = mocap_plot3D(R, L, timeVec, onsetIdx_R, onsetIdx_L, ...
            onsetTime_R, onsetTime_L, label);

        fprintf('  Auto onset → R: ');
        if ~isnan(onsetTime_R), fprintf('%.3f s', onsetTime_R); else, fprintf('not detected'); end
        fprintf('   L: ');
        if ~isnan(onsetTime_L), fprintf('%.3f s', onsetTime_L); else, fprintf('not detected'); end
        fprintf('\n');
        fprintf('  Rotate the 3D plot, then press Enter here to open correction dialog...\n');
        pause;   % wait for user to finish rotating before dialog pops up

        corrected = mocap_correctionDialog(timeVec, R, L, fig3d);

        % Update trialResults if the user corrected this trial
        rowIdx = trialResults.Level == lvlToPlot & trialResults.Rep == repToPlot;
        if ~isnan(corrected.R_time) || ~isnan(corrected.L_time)
            [newOnset, newHand] = mocap_pickFirstHand(corrected.R_time, corrected.L_time);
            % Fall back to auto if only one hand was corrected
            if isnan(corrected.R_time), newRt = onsetTime_R; else, newRt = corrected.R_time; end
            if isnan(corrected.L_time), newLt = onsetTime_L; else, newLt = corrected.L_time; end
            [newOnset, newHand] = mocap_pickFirstHand(newRt, newLt);

            trialResults.MvOn_delay_sec(rowIdx) = newOnset;
            trialResults.WhichHand(rowIdx)      = newHand;
            trialResults.DetectionFailed(rowIdx) = false;
            fprintf('  ✔ trialResults updated: Lv%d Rep%d → %.3f s (%s)\n', ...
                lvlToPlot, repToPlot, newOnset, newHand);
        else
            fprintf('  No correction applied.\n');
        end

        fprintf('\n');

    end  % review loop

    % Save updated results to workspace
    assignin('base', 'trialResults_training', trialResults);
    fprintf('[%s] trialResults_training saved to workspace.\n', subject);

    % =================================================================
    %  SORT + SAVE EEG  (uncomment with insertion block above)
    % =================================================================
    % [~, sortIdx] = sort([EEG.event.latency]);
    % EEG.event    = EEG.event(sortIdx);
    % EEG          = eeg_checkset(EEG);
    % EEG          = pop_saveset(EEG, ...
    %     'filename', [subject '_train_MvOn.set'], 'filepath', eegFilePath);

end  % subject loop