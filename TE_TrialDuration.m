clear; clc; close all;
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab;

baseFolderPath = '/home/acatalano/Desktop/HeroesData';
subjects = {'LV04','LV05','LV06','LV07','LV08','LV09','LV10','LV11','LV12','LV13','LV14','LV15','LV16','LV17','LV18','LV19','LV20'};
%subjects = {'LV06'};
nSubjects = numel(subjects);
durations_matrix_TE1 = NaN(5, nSubjects);
durations_matrix_TE2 = NaN(5, nSubjects);

for i = 1:nSubjects
    subject = subjects{i};
    elasticiPath = fullfile(baseFolderPath, subject, 'Elastici');
    mocapPath    = fullfile(baseFolderPath, subject, 'MocapData');

    fprintf('\n=== Processing %s ===\n', subject);

    % --------------------------
    % LOOP OVER TE1 AND TE2
    % --------------------------
    for teNum = 1:2
        datasetFilename = sprintf('%s_TE%d_final.set', subject, teNum);
        datasetFullPath = fullfile(elasticiPath, datasetFilename);
        durations_sec = [];

        if isfile(datasetFullPath)
            % -----------------------------------
            % EEG PATH
            % -----------------------------------
            EEG = pop_loadset('filename', datasetFilename, 'filepath', elasticiPath);
            events = EEG.event;
            fs = EEG.srate;
            %if subject == 'LV06'
            if ~strcmp(subject, 'LV06')
                % for evIdx = 1:length(events)
                %     if contains(events(evIdx).code, 'Te')
                %         Ts_latency = events(evIdx).latency;
                %         for nextIdx = evIdx+1:length(events)
                %             if isfield(events(nextIdx), 'code') && ...
                %                (contains(events(nextIdx).code, 'Ts') || ...
                %                 contains(events(nextIdx).code, 'Response') || ...
                %                 contains(events(nextIdx).code, 'Ls'))
                %                 dur = (events(nextIdx).latency - Ts_latency) / fs;
                %                 durations_sec(end+1,1) = dur;
                %                 break;
                %             end
                %         end
                %     end
                % end
            %else

                for evIdx = 1:length(events)
                    if contains(events(evIdx).code, 'Ts')
                        Ts_latency = events(evIdx).latency;
                        for nextIdx = evIdx+1:length(events)
                            if isfield(events(nextIdx), 'code') && ...
                               (contains(events(nextIdx).code, 'Te') || ...
                                contains(events(nextIdx).code, 'Response') || ...
                                contains(events(nextIdx).code, 'L'))
                                dur = (events(nextIdx).latency - Ts_latency) / fs;
                                durations_sec(end+1,1) = dur;
                                break;
                            end
                        end
                    end
                end
            end
            sourceType1 = 'EEG';

        
            % -----------------------------------
            % MOCAP PATH (FALLBACK)
            % -----------------------------------
            durations_secMocap = NaN(5, 1);

            for shapeNum = 1:5
                txtFile = fullfile(mocapPath, sprintf('Shape%dAcq%d.txt', shapeNum, teNum));
                if ~isfile(txtFile)
                    warning('Missing file: %s', txtFile);
                    continue;
                end

                try
                    
                    T = readtable(txtFile);
                    if any(strcmp(T.Properties.VariableNames, 'CumulativeTime'))
                        timeVec = T.CumulativeTime;
                        if ~isempty(timeVec)
                            durations_secMocap(shapeNum) = timeVec(end) - timeVec(1);
                        end
                    else
                        warning('No CumulativeTime column in %s', txtFile);
                    end
                catch ME
                    warning('Could not read %s (%s)', txtFile, ME.message);
                end
            end
            sourceType = 'Mocap';
        end

        % Trim to max_trials
        %durations_secMocap = durations_secMocap(1:min(length(durations_secMocap), max_trials));

        % Store results
        if teNum == 1
            durations_matrix_TE1(1:length(durations_sec), i) = durations_sec;
            durations_matrix_TE1Mocap(1:length(durations_secMocap), i) = durations_secMocap;
        else
            durations_matrix_TE2(1:length(durations_sec), i) = durations_sec;
            durations_matrix_TE2_Mocap(1:length(durations_secMocap), i) = durations_secMocap;
        end

        if ~strcmp(subject, 'LV06')
            fprintf('  TE%d (Mocap): %d trials, mean = %.2fs\n', ...
                teNum, sum(~isnan(durations_secMocap)), mean(durations_secMocap, 'omitnan'));
            fprintf('  TE%d (EEG): %d trials, mean = %.2fs\n', ...
                teNum, sum(~isnan(durations_sec)), mean(durations_sec, 'omitnan'));
        else
            fprintf('  TE%d (Mocap): %d trials, mean = %.2fs\n', ...
                teNum, sum(~isnan(durations_secMocap)), mean(durations_secMocap, 'omitnan'));
        end
    end
end

% Save both matrices
%save(fullfile(baseFolderPath, 'durations_TE1_TE2_struct.mat'), 'durations_matrix_TE1', 'durations_matrix_TE2');
%% =========================
% CALCULATE MOCAP-EEG OFFSET FOR EACH TRIAL (EXCLUDING LV06)
% =========================
lv06_idx = find(strcmp(subjects, 'LV06'));
other_subjects_idx = setdiff(1:nSubjects, lv06_idx);

% Calculate offset (Mocap - EEG) for each trial position
offset_TE1_per_trial = NaN(5, 1);
offset_TE2_per_trial = NaN(5, 1);

fprintf('\n=== Calculating Mocap-EEG offsets (excluding LV06) ===\n');

% TE1 offsets
fprintf('\nTE1 offsets per trial:\n');
for trial_pos = 1:5
    mocap_vals = durations_matrix_TE1Mocap(trial_pos, other_subjects_idx);
    eeg_vals = durations_matrix_TE1(trial_pos, other_subjects_idx);
    
    % Only use pairs where both values exist
    valid_pairs = ~isnan(mocap_vals) & ~isnan(eeg_vals);
    
    if sum(valid_pairs) > 0
        offsets = mocap_vals(valid_pairs) - eeg_vals(valid_pairs);
        offset_TE1_per_trial(trial_pos) = mean(offsets);
        fprintf('  Trial %d: %.2fs (n=%d pairs)\n', trial_pos, offset_TE1_per_trial(trial_pos), sum(valid_pairs));
    else
        fprintf('  Trial %d: No valid pairs\n', trial_pos);
    end
end

% TE2 offsets
fprintf('\nTE2 offsets per trial:\n');
for trial_pos = 1:5
    mocap_vals = durations_matrix_TE2_Mocap(trial_pos, other_subjects_idx);
    eeg_vals = durations_matrix_TE2(trial_pos, other_subjects_idx);
    
    valid_pairs = ~isnan(mocap_vals) & ~isnan(eeg_vals);
    
    if sum(valid_pairs) > 0
        offsets = mocap_vals(valid_pairs) - eeg_vals(valid_pairs);
        offset_TE2_per_trial(trial_pos) = mean(offsets);
        fprintf('  Trial %d: %.2fs (n=%d pairs)\n', trial_pos, offset_TE2_per_trial(trial_pos), sum(valid_pairs));
    else
        fprintf('  Trial %d: No valid pairs\n', trial_pos);
    end
end

%% =========================
% ESTIMATE LV06 EEG DURATIONS FROM MOCAP
% =========================
fprintf('\n=== Estimating LV06 EEG durations from Mocap ===\n');

% TE1
lv06_mocap_TE1 = durations_matrix_TE1Mocap(:, lv06_idx);
lv06_eeg_TE1_estimated = NaN(5, 1);

fprintf('\nLV06 TE1:\n');
for trial_pos = 1:5
    if ~isnan(lv06_mocap_TE1(trial_pos)) && ~isnan(offset_TE1_per_trial(trial_pos))
        lv06_eeg_TE1_estimated(trial_pos) = lv06_mocap_TE1(trial_pos) - offset_TE1_per_trial(trial_pos);
        fprintf('  Trial %d: Mocap=%.2fs, Offset=%.2fs → EEG=%.2fs\n', ...
            trial_pos, lv06_mocap_TE1(trial_pos), offset_TE1_per_trial(trial_pos), lv06_eeg_TE1_estimated(trial_pos));
    else
        fprintf('  Trial %d: Cannot estimate (missing data)\n', trial_pos);
    end
end

% TE2
lv06_mocap_TE2 = durations_matrix_TE2_Mocap(:, lv06_idx);
lv06_eeg_TE2_estimated = NaN(5, 1);

fprintf('\nLV06 TE2:\n');
for trial_pos = 1:5
    if ~isnan(lv06_mocap_TE2(trial_pos)) && ~isnan(offset_TE2_per_trial(trial_pos))
        lv06_eeg_TE2_estimated(trial_pos) = lv06_mocap_TE2(trial_pos) - offset_TE2_per_trial(trial_pos);
        fprintf('  Trial %d: Mocap=%.2fs, Offset=%.2fs → EEG=%.2fs\n', ...
            trial_pos, lv06_mocap_TE2(trial_pos), offset_TE2_per_trial(trial_pos), lv06_eeg_TE2_estimated(trial_pos));
    else
        fprintf('  Trial %d: Cannot estimate (missing data)\n', trial_pos);
    end
end

% Store LV06 estimated EEG durations in the matrices
durations_matrix_TE1(:, lv06_idx) = lv06_eeg_TE1_estimated;
durations_matrix_TE2(:, lv06_idx) = lv06_eeg_TE2_estimated;

fprintf('\nLV06 TE1 estimated mean: %.2fs\n', mean(lv06_eeg_TE1_estimated, 'omitnan'));
fprintf('LV06 TE2 estimated mean: %.2fs\n', mean(lv06_eeg_TE2_estimated, 'omitnan'));

%% =========================
% COMPARISON BETWEEN TE1 AND TE2
% =========================
baseFolderPath = '/home/acatalano/Desktop/HeroesData';
subjects = {'LV04','LV05','LV06','LV07','LV08','LV09','LV10','LV11','LV12','LV13','LV14','LV15','LV16','LV17','LV18','LV19','LV20'};
load(fullfile(baseFolderPath, 'TE1_durations_matrix.mat'));
load(fullfile(baseFolderPath, 'TE2_durations_matrix.mat'));
nSubjects = numel(subjects);

durations_matrix_TE1(:,16)=[];
durations_matrix_TE2(:,16) = [];
durations_matrix_TE1(:,6)=[];
durations_matrix_TE2(:,6) = [];

mean_TE1 = mean(durations_matrix_TE1, 1, 'omitnan');
mean_TE2 = mean(durations_matrix_TE2, 1, 'omitnan');

figure;
bar([mean_TE1' mean_TE2']);
xlabel('Subjects');
ylabel('Mean Trial Duration (s)');
title('Comparison between subject Mean Trial Duration: TE1 vs TE2');
legend({'TE1','TE2'}, 'Location','northwest');
xticks(1:nSubjects);
xticklabels(subjects);

diff_means = mean_TE1 - mean_TE2;
[h_diff,p_diff] = lillietest(diff_means);
% =========================
% STATISTICAL TEST (paired)
% =========================
validIdx = ~isnan(mean_TE1) & ~isnan(mean_TE2);
[~, pval] = ttest(mean_TE1(validIdx), mean_TE2(validIdx));

fprintf('\nPaired t-test TE1 vs TE2:\n');
fprintf('p-value = %.4f\n', pval);
if pval < 0.05
    disp('→ Significant difference between TE1 and TE2.');
else
    disp('→ No significant difference between TE1 and TE2.');
end
%
Y = [mean_TE1(:), mean_TE2(:)];
Y = Y(all(~isnan(Y),2), :);

groups = [repmat({'TE1'}, numel(mean_TE1), 1); ...
          repmat({'TE2'}, numel(mean_TE2), 1)];
figure;
h_axes = gca;
hold on;

vp = violinplot(Y);

vp(1).FaceColor = [0.63 0.84 0.97];
vp(2).FaceColor = [0.63 0.65 0.97];

% Scatter individual subject means
x1 = 1 + 0.05*randn(size(Y,1),1);
x2 = 2 + 0.05*randn(size(Y,1),1);

scatter(x1, Y(:,1), 40, 'k', 'filled', 'MarkerFaceAlpha', 0.2);
scatter(x2, Y(:,2), 40, 'k', 'filled', 'MarkerFaceAlpha', 0.2);

xticklabels({'TE1','TE2'});

ylabel('Mean Trial Duration (s)');
title('Mean Trial Duration per Subject');
box on;
