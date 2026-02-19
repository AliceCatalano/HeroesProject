% =========================================================================
%  Test_movementOnSet_v3.m
%
%  Requires:  MoCap_helpers.m  (same folder or on MATLAB path)
%
%  FILE STRUCTURE:
%    basePath/
%      <subject>/
%        Elastici/
%          <subject>_TE1_final.set    ← Acquisition 1 EEG
%          <subject>_TE2_final.set    ← Acquisition 2 EEG
%        TestMocapData/
%          Shape<N>Acq<M>.txt         ← N = 1..5, M = 1..2
%
%  MAPPING:
%    TE1 file → 5 Ts events → Shape1Acq1 … Shape5Acq1  (sequential)
%    TE2 file → 5 Ts events → Shape1Acq2 … Shape5Acq2  (sequential)
%
%  WORKFLOW:
%    1. For each subject: loop over Acq1 then Acq2
%       → load correct EEG file, find 5 Ts events, detect MoCap onset
%    2. Combine results across both acquisitions → single trialResults table
%    3. Summary bar chart
%    4. Interactive review loop (rotate3d + manual correction)
% =========================================================================

clear; clc;

% ---- Add helpers folder to path -----------------------------------------
% All mocap_* functions live in the MoCap_helpers subfolder.
addpath(fullfile(fileparts(mfilename('fullpath')), 'MoCap_helpers'));
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab;

% =========================================================================
%  PARAMETERS
% =========================================================================
basePath          = '/home/acatalano/Desktop/HeroesData';
%subjects          = {'LV18'};
TEST_MOCAP_SUBDIR = 'MocapData';
EEG_SUBDIR        = 'Elastici';        % subfolder containing TE1/TE2 sets
EEG_TAG           = 'TE';              % filename tag: <subject>_TE<acq>_final.set
AcqSets           = [1, 2];
numShapes         = 5;                 % shapes per acquisition = Ts events per file

% ---- Load MoCap-EEG offset matrices -------------------------------------
% These matrices store the time difference: MoCap_duration - EEG_duration
% This tells us how much earlier the MoCap started relative to Ts.
% offset[shape, subject] = time from mocap t=0 to Ts firing
load(fullfile(basePath, 'Elastici/TE1_MOCAP_durations_matrix.mat'), 'durations_matrix_TE1Mocap');
load(fullfile(basePath, 'Elastici/TE2_MOCAP_durations_matrix.mat'), 'durations_matrix_TE2_Mocap');
load(fullfile(basePath, 'Elastici/TE1_durations_matrix.mat'), 'durations_matrix_TE1');
load(fullfile(basePath, 'Elastici/TE2_durations_matrix.mat'), 'durations_matrix_TE2');

% Compute offset matrices: mocap_start_to_Ts[shape, subject]
offset_TE1 = durations_matrix_TE1Mocap - durations_matrix_TE1;  % (5 x nSubjects)
offset_TE2 = durations_matrix_TE2_Mocap - durations_matrix_TE2;

% Map subject names to column indices in the matrices
% (Adjust this mapping if your matrices use a different subject order)
subjects = {'LV04','LV05','LV06','LV07','LV08','LV09','LV10','LV11', 'LV12','LV13','LV14','LV15','LV16','LV17','LV18','LV20'};

BASELINE_SEC     = 0.5;   % baseline BEFORE Ts (within the mocap pre-buffer)
MAX_SEARCH_SEC   = 10.0;   % search window AFTER Ts
SPEED_NSIGMA     = 4.0;
MIN_SUSTAIN      = 3;
MOCAP_HZ_DEFAULT = 60;

%% =========================================================================
%  MAIN LOOP — subjects
% =========================================================================
for j = 1:numel(subjects)

    subject     = subjects{j};
    eegFilePath = fullfile(basePath, subject, EEG_SUBDIR);

    % Pre-allocate combined results for all acquisitions
    nTotal       = numShapes * numel(AcqSets);
    trialResults = table( ...
        zeros(nTotal,1), zeros(nTotal,1), ...
        NaN(nTotal,1),   NaN(nTotal,1), ...
        NaN(nTotal,1),   strings(nTotal,1), ...
        false(nTotal,1), ...
        'VariableNames', {'Shape', 'Acq', ...
                          'Ts_latency_samples', 'Ts_latency_sec', ...
                          'MvOn_delay_sec', 'WhichHand', 'DetectionFailed'});

    % Store loaded EEG objects so the review loop can access them for saving
    EEG_byAcq = cell(1, numel(AcqSets));

    % =====================================================================
    %  ACQUISITION LOOP — one EEG file per acquisition
    % =====================================================================
    for ai = 1:numel(AcqSets)

        acq        = AcqSets(ai);
        eegFilename = sprintf('%s_%s%d_final.set', subject, EEG_TAG, acq);

        fprintf('\n[%s] Loading %s\n', subject, eegFilename);
        EEG = pop_loadset('filename', eegFilename, 'filepath', eegFilePath);
        [ALLEEG, EEG, CURRENTSET] = eeg_store(ALLEEG, EEG, 0);
        EEG_byAcq{ai} = EEG;

        TsIdx = find(strcmp({EEG.event.code}, 'Ts'));
        fprintf('  Found %d Ts events (expected %d)\n', numel(TsIdx), numShapes);

        if numel(TsIdx) ~= numShapes
            warning('[%s] Acq%d: expected %d Ts events, found %d. Skipping acquisition.', ...
                subject, acq, numShapes, numel(TsIdx));
            % Mark all trials for this acq as failed
            rows = (ai-1)*numShapes + (1:numShapes);
            trialResults.Shape(rows)           = (1:numShapes)';
            trialResults.Acq(rows)             = acq;
            trialResults.DetectionFailed(rows) = true;
            continue;
        end

        % ------------------------------------------------------------------
        %  TRIAL LOOP — 5 shapes within this acquisition
        % ------------------------------------------------------------------
        for si = 1:numShapes

            shape  = si;
            rowIdx = (ai-1)*numShapes + si;   % row in combined trialResults

            trialResults.Shape(rowIdx) = shape;
            trialResults.Acq(rowIdx)   = acq;

            tsLat = EEG.event(TsIdx(si)).latency;
            trialResults.Ts_latency_samples(rowIdx) = tsLat;
            trialResults.Ts_latency_sec(rowIdx)     = (tsLat - 1) / EEG.srate;

            % --- Get mocap-to-Ts offset for this subject and shape --------
            subjIdx = find(strcmp(subjects, subject));
            if isempty(subjIdx)
                warning('  Subject %s not found in offset matrix. Using offset=0.', subject);
                ts_offset = 0;
            else
                if acq == 1
                    ts_offset = offset_TE1(shape, subjIdx);
                else
                    ts_offset = offset_TE2(shape, subjIdx);
                end
                if isnan(ts_offset)
                    warning('  No offset data for %s Shape%d Acq%d. Using offset=0.', ...
                        subject, shape, acq);
                    ts_offset = 0;
                end
            end

            fprintf('  [S%d A%d] Mocap starts %.3f s before Ts\n', shape, acq, ts_offset);

            % --- Load MoCap file -----------------------------------------
            mocapFile = fullfile(basePath, subject, TEST_MOCAP_SUBDIR, ...
                sprintf('Shape%dAcq%d.txt', shape, acq));

            if ~isfile(mocapFile)
                warning('  Missing: %s', mocapFile);
                trialResults.DetectionFailed(rowIdx) = true;
                continue;
            end

            data    = readtable(mocapFile);
            timeVec = mocap_getTimeVec(data, MOCAP_HZ_DEFAULT);
            nSamp   = height(data);

            R = [data.rightH_Pos_X, data.rightH_Pos_Y, data.rightH_Pos_Z];
            L = [data.leftH_Pos_X,  data.leftH_Pos_Y,  data.leftH_Pos_Z];

            % --- 3D speed ------------------------------------------------
            dt = diff(timeVec);
            dt(dt <= 0) = median(dt(dt > 0));
            speed_R = [0; vecnorm(diff(R), 2, 2) ./ dt];
            speed_L = [0; vecnorm(diff(L), 2, 2) ./ dt];

            % --- Windows relative to Ts ----------------------------------
            % Baseline: BEFORE Ts (within the pre-buffer)
            % Search: AFTER Ts
            baseStart = find(timeVec >= ts_offset - BASELINE_SEC, 1);
            baseEnd   = find(timeVec >= ts_offset, 1);
            searchEnd = find(timeVec <= ts_offset + MAX_SEARCH_SEC, 1, 'last');

            if isempty(baseStart), baseStart = 1;                end
            if isempty(baseEnd),   baseEnd   = baseStart + 1;    end
            if isempty(searchEnd), searchEnd = nSamp;            end

            thr_R = mean(speed_R(baseStart:baseEnd)) + SPEED_NSIGMA * std(speed_R(baseStart:baseEnd));
            thr_L = mean(speed_L(baseStart:baseEnd)) + SPEED_NSIGMA * std(speed_L(baseStart:baseEnd));

            % --- Detect --------------------------------------------------
            [onsetTime_R_abs, ~] = mocap_detectOnset(speed_R, timeVec, thr_R, baseEnd, searchEnd, MIN_SUSTAIN);
            [onsetTime_L_abs, ~] = mocap_detectOnset(speed_L, timeVec, thr_L, baseEnd, searchEnd, MIN_SUSTAIN);

            % Convert absolute mocap times to delays relative to Ts
            if ~isnan(onsetTime_R_abs)
                onsetTime_R = onsetTime_R_abs - ts_offset;
            else
                onsetTime_R = NaN;
            end
            if ~isnan(onsetTime_L_abs)
                onsetTime_L = onsetTime_L_abs - ts_offset;
            else
                onsetTime_L = NaN;
            end

            [onsetTime, whichHand] = mocap_pickFirstHand(onsetTime_R, onsetTime_L);

            if ~isnan(onsetTime)
                trialResults.MvOn_delay_sec(rowIdx) = onsetTime;
                trialResults.WhichHand(rowIdx)      = whichHand;
                fprintf('  ✔ S%d A%d: %s hand at %.3f s after Ts (mocap t=%.3f s)\n', ...
                    shape, acq, whichHand, onsetTime, onsetTime + ts_offset);
            else
                trialResults.DetectionFailed(rowIdx) = true;
                warning('  ✘ S%d A%d: no onset within %.1f s after Ts', ...
                    shape, acq, MAX_SEARCH_SEC);
            end

            % =============================================================
            %  INSERT MvOn INTO EEG  (uncomment when validated)
            %  Note: EEG_byAcq{ai} is updated; save happens after review loop
            % =============================================================
            if ~isnan(onsetTime)
                newEv          = EEG_byAcq{ai}.event(TsIdx(si));
                newEv.type     = 'MvOn';
                newEv.code     = 'MvOn';
                newEv.latency  = tsLat + onsetTime * EEG_byAcq{ai}.srate;
                newEv.duration = 0;
                if isfield(newEv, 'urevent')
                    newEv.urevent = length(EEG_byAcq{ai}.urevent) + 1;
                end
                EEG_byAcq{ai}.event(end+1) = newEv; %#ok<AGROW>
                EEG_byAcq{ai} = pop_saveset( EEG_byAcq{ai}, 'filename', [subject,'_TE' AcqSets '_MovOnSet.set'], 'filepath', eegFilePath);

            end

        end  % shape loop

    end  % acquisition loop

    % ---- Console summary + combined plot --------------------------------
    fprintf('\n--- Combined Results [%s] ---\n', subject);
    disp(trialResults);
    nOk = sum(~trialResults.DetectionFailed);
    fprintf('Detection rate: %d/%d (%.0f%%)\n\n', nOk, nTotal, 100*nOk/nTotal);

    mocap_delaySummary(trialResults, subject, 'Test', 'Shape', 'Acq');

    % =====================================================================
    %  INTERACTIVE REVIEW LOOP
    %  Rotate the 3D plot freely, then press Enter to open correction dialog.
    %  Type Shape = 0 to exit.
    % =====================================================================
    fprintf('\n=== Interactive Review (Test) ===\n');
    fprintf('  Tip: rotate the 3D plot with the mouse before correcting.\n');
    fprintf('  Type Shape = 0 to finish.\n\n');

    % while true
    % 
    %     shapeToPlot = input('Shape to review (0 = done): ');
    %     if shapeToPlot == 0, break; end
    %     acqToPlot = input('Acquisition (1 or 2): ');
    % 
    %     % Get offset for this subject/shape/acq
    %     subjIdx = find(strcmp(subjects, subject));
    %     if isempty(subjIdx)
    %         ts_offset_plot = 0;
    %     else
    %         if acqToPlot == 1
    %             ts_offset_plot = offset_TE1(shapeToPlot, subjIdx);
    %         else
    %             ts_offset_plot = offset_TE2(shapeToPlot, subjIdx);
    %         end
    %         if isnan(ts_offset_plot), ts_offset_plot = 0; end
    %     end
    % 
    %     mocapFile = fullfile(basePath, subject, TEST_MOCAP_SUBDIR, ...
    %         sprintf('Shape%dAcq%d.txt', shapeToPlot, acqToPlot));
    % 
    %     if ~isfile(mocapFile)
    %         fprintf('  File not found: %s\n', mocapFile);
    %         continue;
    %     end
    % 
    %     % Recompute for display
    %     data    = readtable(mocapFile);
    %     timeVec = mocap_getTimeVec(data, MOCAP_HZ_DEFAULT);
    %     nSamp   = height(data);
    % 
    %     R = [data.rightH_Pos_X, data.rightH_Pos_Y, data.rightH_Pos_Z];
    %     L = [data.leftH_Pos_X,  data.leftH_Pos_Y,  data.leftH_Pos_Z];
    % 
    %     dt = diff(timeVec);
    %     dt(dt <= 0) = median(dt(dt > 0));
    %     speed_R = [0; vecnorm(diff(R), 2, 2) ./ dt];
    %     speed_L = [0; vecnorm(diff(L), 2, 2) ./ dt];
    % 
    %     baseStart = find(timeVec >= ts_offset_plot - BASELINE_SEC, 1);
    %     baseEnd   = find(timeVec >= ts_offset_plot, 1);
    %     searchEnd = find(timeVec <= ts_offset_plot + MAX_SEARCH_SEC, 1, 'last');
    %     if isempty(baseStart), baseStart = 1;             end
    %     if isempty(baseEnd),   baseEnd   = baseStart + 1; end
    %     if isempty(searchEnd), searchEnd = nSamp;         end
    % 
    %     thr_R = mean(speed_R(baseStart:baseEnd)) + SPEED_NSIGMA * std(speed_R(baseStart:baseEnd));
    %     thr_L = mean(speed_L(baseStart:baseEnd)) + SPEED_NSIGMA * std(speed_L(baseStart:baseEnd));
    % 
    %     [onsetTime_R_abs, onsetIdx_R] = mocap_detectOnset(speed_R, timeVec, thr_R, baseEnd, searchEnd, MIN_SUSTAIN);
    %     [onsetTime_L_abs, onsetIdx_L] = mocap_detectOnset(speed_L, timeVec, thr_L, baseEnd, searchEnd, MIN_SUSTAIN);
    % 
    %     % Convert to delays relative to Ts
    %     if ~isnan(onsetTime_R_abs)
    %         onsetTime_R = onsetTime_R_abs - ts_offset_plot;
    %     else
    %         onsetTime_R = NaN;
    %     end
    %     if ~isnan(onsetTime_L_abs)
    %         onsetTime_L = onsetTime_L_abs - ts_offset_plot;
    %     else
    %         onsetTime_L = NaN;
    %     end
    % 
    %     label = sprintf('Test  Shape%d  Acq%d  (Ts at mocap t=%.3fs)', ...
    %         shapeToPlot, acqToPlot, ts_offset_plot);
    %     fig3d = mocap_plot3D(R, L, timeVec, onsetIdx_R, onsetIdx_L, ...
    %         onsetTime_R, onsetTime_L, ts_offset_plot, label);
    % 
    %     fprintf('  Auto onset → R: ');
    %     if ~isnan(onsetTime_R), fprintf('%.3f s', onsetTime_R); else, fprintf('not detected'); end
    %     fprintf('   L: ');
    %     if ~isnan(onsetTime_L), fprintf('%.3f s', onsetTime_L); else, fprintf('not detected'); end
    %     fprintf('\n  Rotate the 3D plot, then press Enter to open correction dialog...\n');
    %     pause;

        % corrected = mocap_correctionDialog(timeVec, R, L, fig3d);
        % 
        % % Update trialResults (and EEG_byAcq if insertion is active)
        % rowMask = trialResults.Shape == shapeToPlot & trialResults.Acq == acqToPlot;
        % if ~isnan(corrected.R_time) || ~isnan(corrected.L_time)
        %     newRt = corrected.R_time; if isnan(newRt), newRt = onsetTime_R; end
        %     newLt = corrected.L_time; if isnan(newLt), newLt = onsetTime_L; end
        %     [newOnset, newHand] = mocap_pickFirstHand(newRt, newLt);
        % 
        %     trialResults.MvOn_delay_sec(rowMask) = newOnset;
        %     trialResults.WhichHand(rowMask)      = newHand;
        %     trialResults.DetectionFailed(rowMask) = false;
        %     fprintf('  ✔ Updated: Shape%d Acq%d → %.3f s (%s)\n', ...
        %         shapeToPlot, acqToPlot, newOnset, newHand);
        % else
        %     fprintf('  No correction applied.\n');
        % end
        % 
        % fprintf('\n');

    %end  % review loop

    % Save combined table to workspace
    assignin('base', 'trialResults_test', trialResults);
    fprintf('[%s] trialResults_test saved to workspace.\n', subject);

    % =====================================================================
    %  SORT + SAVE EACH EEG FILE  (uncomment with insertion block above)
    % =====================================================================
    % for ai = 1:numel(AcqSets)
    %     acq    = AcqSets(ai);
    %     EEGout = EEG_byAcq{ai};
    %     [~, sortIdx]    = sort([EEGout.event.latency]);
    %     EEGout.event    = EEGout.event(sortIdx);
    %     EEGout          = eeg_checkset(EEGout);
    %     saveName        = sprintf('%s_%s%d_MvOn.set', subject, EEG_TAG, acq);
    %     pop_saveset(EEGout, 'filename', saveName, 'filepath', eegFilePath);
    %     fprintf('Saved: %s\n', saveName);
    % end

end  % subject loop

%%
shapeToPlot = input('Shape to review (0 = done): ');
acqToPlot = input('Acquisition (1 or 2): ');

% Get offset for this subject/shape/acq
subjIdx = find(strcmp(subjects, subject));
if isempty(subjIdx)
    ts_offset_plot = 0;
else
    if acqToPlot == 1
        ts_offset_plot = offset_TE1(shapeToPlot, subjIdx);
    else
        ts_offset_plot = offset_TE2(shapeToPlot, subjIdx);
    end
    if isnan(ts_offset_plot), ts_offset_plot = 0; end
end

mocapFile = fullfile(basePath, subject, TEST_MOCAP_SUBDIR,sprintf('Shape%dAcq%d.txt', shapeToPlot, acqToPlot));

if ~isfile(mocapFile)
    fprintf('  File not found: %s\n', mocapFile);

end

% Recompute for display
data    = readtable(mocapFile);
timeVec = mocap_getTimeVec(data, MOCAP_HZ_DEFAULT);
nSamp   = height(data);

R = [data.rightH_Pos_X, data.rightH_Pos_Y, data.rightH_Pos_Z];
L = [data.leftH_Pos_X,  data.leftH_Pos_Y,  data.leftH_Pos_Z];

dt = diff(timeVec);
dt(dt <= 0) = median(dt(dt > 0));
speed_R = [0; vecnorm(diff(R), 2, 2) ./ dt];
speed_L = [0; vecnorm(diff(L), 2, 2) ./ dt];

baseStart = find(timeVec >= ts_offset_plot - BASELINE_SEC, 1);
baseEnd   = find(timeVec >= ts_offset_plot, 1);
searchEnd = find(timeVec <= ts_offset_plot + 6, 1, 'last');
if isempty(baseStart), baseStart = 1;             end
if isempty(baseEnd),   baseEnd   = baseStart + 1; end
if isempty(searchEnd), searchEnd = nSamp;         end

thr_R = mean(speed_R(baseStart:baseEnd)) + SPEED_NSIGMA * std(speed_R(baseStart:baseEnd));
thr_L = mean(speed_L(baseStart:baseEnd)) + SPEED_NSIGMA * std(speed_L(baseStart:baseEnd));

[onsetTime_R_abs, onsetIdx_R] = mocap_detectOnset(speed_R, timeVec, thr_R, baseEnd, searchEnd, MIN_SUSTAIN);
[onsetTime_L_abs, onsetIdx_L] = mocap_detectOnset(speed_L, timeVec, thr_L, baseEnd, searchEnd, MIN_SUSTAIN);

% Convert to delays relative to Ts
if ~isnan(onsetTime_R_abs)
    onsetTime_R = onsetTime_R_abs - ts_offset_plot;
else
    onsetTime_R = NaN;
end
if ~isnan(onsetTime_L_abs)
    onsetTime_L = onsetTime_L_abs - ts_offset_plot;
else
    onsetTime_L = NaN;
end

label = sprintf('Test  Shape%d  Acq%d  (Ts at mocap t=%.3fs)', ...
    shapeToPlot, acqToPlot, ts_offset_plot);
fig3d = mocap_plot3D(R, L, timeVec, onsetIdx_R, onsetIdx_L, ...
    onsetTime_R, onsetTime_L, ts_offset_plot, label);

fprintf('  Auto onset → R: ');
if ~isnan(onsetTime_R), fprintf('%.3f s', onsetTime_R); else, fprintf('not detected'); end
fprintf('   L: ');
if ~isnan(onsetTime_L), fprintf('%.3f s', onsetTime_L); else, fprintf('not detected'); end
fprintf('\n  Rotate the 3D plot, then press Enter to open correction dialog...\n');
pause;

corrected = mocap_correctionDialog(timeVec, R, L, fig3d);

% Update trialResults (and EEG_byAcq if insertion is active)
rowMask = trialResults.Shape == shapeToPlot & trialResults.Acq == acqToPlot;
if ~isnan(corrected.R_time) || ~isnan(corrected.L_time)
    newRt = corrected.R_time; if isnan(newRt), newRt = onsetTime_R; end
    newLt = corrected.L_time; if isnan(newLt), newLt = onsetTime_L; end
    [newOnset, newHand] = mocap_pickFirstHand(newRt, newLt);

    trialResults.MvOn_delay_sec(rowMask) = newOnset;
    trialResults.WhichHand(rowMask)      = newHand;
    trialResults.DetectionFailed(rowMask) = false;
    fprintf('  ✔ Updated: Shape%d Acq%d → %.3f s (%s)\n', ...
        shapeToPlot, acqToPlot, newOnset, newHand);
else
    fprintf('  No correction applied.\n');
end

fprintf('\n');
%%
fprintf('\n=== Sequential 3D Review ===\n');
fprintf('Press ENTER to move to next repetition.\n\n');

for si = 1:numel(subjects)

    subject = subjects{si};   % <-- THIS WAS MISSING
    fprintf('\n===== SUBJECT %s =====\n', subject);

    for ai = 1:numel(AcqSets)

        acqToPlot = AcqSets(ai);

        for shapeToPlot = 1:numShapes

            % ---- Offset ----
            subjIdx = find(strcmp(subjects, subject));
            if isempty(subjIdx)
                ts_offset_plot = 0;
            else
                if acqToPlot == 1
                    ts_offset_plot = offset_TE1(shapeToPlot, subjIdx);
                else
                    ts_offset_plot = offset_TE2(shapeToPlot, subjIdx);
                end
                if isnan(ts_offset_plot), ts_offset_plot = 0; end
            end

            % ---- Load MoCap ----
            mocapFile = fullfile(basePath, subject, TEST_MOCAP_SUBDIR, ...
                sprintf('Shape%dAcq%d.txt', shapeToPlot, acqToPlot));

            if ~isfile(mocapFile)
                fprintf('Missing: %s\n', mocapFile);
                continue;
            end

            data    = readtable(mocapFile);
            timeVec = mocap_getTimeVec(data, MOCAP_HZ_DEFAULT);
            nSamp   = height(data);

            R = [data.rightH_Pos_X, data.rightH_Pos_Y, data.rightH_Pos_Z];
            L = [data.leftH_Pos_X,  data.leftH_Pos_Y,  data.leftH_Pos_Z];

            % ---- Speed ----
            dt = diff(timeVec);
            dt(dt <= 0) = median(dt(dt > 0));
            speed_R = [0; vecnorm(diff(R), 2, 2) ./ dt];
            speed_L = [0; vecnorm(diff(L), 2, 2) ./ dt];

            baseStart = find(timeVec >= ts_offset_plot - BASELINE_SEC, 1);
            baseEnd   = find(timeVec >= ts_offset_plot, 1);
            searchEnd = find(timeVec <= ts_offset_plot + MAX_SEARCH_SEC, 1, 'last');

            if isempty(baseStart), baseStart = 1; end
            if isempty(baseEnd),   baseEnd   = baseStart + 1; end
            if isempty(searchEnd), searchEnd = nSamp; end

            thr_R = mean(speed_R(baseStart:baseEnd)) + SPEED_NSIGMA * std(speed_R(baseStart:baseEnd));
            thr_L = mean(speed_L(baseStart:baseEnd)) + SPEED_NSIGMA * std(speed_L(baseStart:baseEnd));

            [onsetTime_R_abs, onsetIdx_R] = mocap_detectOnset(speed_R, timeVec, thr_R, baseEnd, searchEnd, MIN_SUSTAIN);
            [onsetTime_L_abs, onsetIdx_L] = mocap_detectOnset(speed_L, timeVec, thr_L, baseEnd, searchEnd, MIN_SUSTAIN);

            % Convert to delay relative to Ts
            if ~isnan(onsetTime_R_abs)
                onsetTime_R = onsetTime_R_abs - ts_offset_plot;
            else
                onsetTime_R = NaN;
            end

            if ~isnan(onsetTime_L_abs)
                onsetTime_L = onsetTime_L_abs - ts_offset_plot;
            else
                onsetTime_L = NaN;
            end

            % ---- Plot ----
            label = sprintf('Subject %s  |  Shape %d  |  Acq %d  |  Ts=%.3fs', ...
                subject, shapeToPlot, acqToPlot, min(onsetTime_R, onsetTime_L));

            fig3d = mocap_plot3D(R, L, timeVec, ...
                onsetIdx_R, onsetIdx_L, ...
                onsetTime_R, onsetTime_L, ...
                ts_offset_plot, label);

            rotate3d on;
            zoom on;
            pan on;

            fprintf('Viewing Shape %d Acq %d. Press ENTER...\n', shapeToPlot, acqToPlot);
            pause;

            if isvalid(fig3d)
                close(fig3d);
            end

        end
    end
end

fprintf('\nFinished sequential review.\n');