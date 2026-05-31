clear; clc; close all;
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab nogui;

baseFolderPath = '/home/acatalano/Desktop/HeroesData';
%subjects  = {'LV04','LV05','LV06','LV07','LV08','LV09','LV10','LV11','LV12','LV13','LV14','LV15','LV16','LV17','LV18','LV19','LV20'};
subjects  = {'LV06'}
nSubjects = numel(subjects);

durations_matrix_TE1      = NaN(5, nSubjects);
durations_matrix_TE2      = NaN(5, nSubjects);
durations_matrix_TE1Mocap = NaN(5, nSubjects);
durations_matrix_TE2Mocap = NaN(5, nSubjects);

for i = 1:nSubjects
    subject      = subjects{i};
    elasticiPath = fullfile(baseFolderPath, subject, 'Elastici');
    mocapPath    = fullfile(baseFolderPath, subject, 'MocapData');
    isLV06       = strcmp(subject, 'LV06');

    fprintf('\n=== Processing %s ===\n', subject);

    for teNum = 1:2

        % --- EEG ---
        if isLV06
            % LV06: use the synthetic-Ts dataset produced by LV06_InsertSyntheticTs.m
            datasetFilename = sprintf('%s_TE%d_final_syntheticTs.set', subject, teNum);
        else
            datasetFilename = sprintf('%s_TE%d_final.set', subject, teNum);
        end

        durations_sec = [];
        if isfile(fullfile(elasticiPath, datasetFilename))
            EEG    = pop_loadset('filename', datasetFilename, 'filepath', elasticiPath);
            events = EEG.event;
            fs     = EEG.srate;

            for evIdx = 1:length(events)
                if isfield(events(evIdx), 'code') && contains(events(evIdx).code, 'Ts')
                    Ts_lat = events(evIdx).latency;
                    for nextIdx = evIdx+1 : length(events)
                        if isfield(events(nextIdx), 'code') && ...
                           (contains(events(nextIdx).code, 'Te')       || ...
                            contains(events(nextIdx).code, 'Response') || ...
                            contains(events(nextIdx).code, 'L'))
                            durations_sec(end+1, 1) = (events(nextIdx).latency - Ts_lat) / fs; %#ok<SAGROW>
                            break;
                        end
                    end
                end
            end
        else
            fprintf('  [SKIP] TE%d EEG file not found\n', teNum);
        end

        % --- Mocap ---
        durations_secMocap = NaN(5, 1);
        for shapeNum = 1:5
            txtFile = fullfile(mocapPath, sprintf('Shape%dAcq%d.txt', shapeNum, teNum));
            if ~isfile(txtFile), continue; end
            try
                T = readtable(txtFile);
                if any(strcmp(T.Properties.VariableNames, 'CumulativeTime'))
                    timeVec = T.CumulativeTime;
                    if ~isempty(timeVec)
                        durations_secMocap(shapeNum) = timeVec(end) - timeVec(1);
                    end
                end
            catch ME
                warning('Could not read %s: %s', txtFile, ME.message);
            end
        end

        % --- Store ---
        n = min(length(durations_sec), 5);
        if teNum == 1
            if n > 0, durations_matrix_TE1(1:n, i) = durations_sec(1:n); end
            durations_matrix_TE1Mocap(:, i) = durations_secMocap;
        else
            if n > 0, durations_matrix_TE2(1:n, i) = durations_sec(1:n); end
            durations_matrix_TE2Mocap(:, i) = durations_secMocap;
        end

        fprintf('  TE%d EEG:   %d trials, mean = %.2fs\n', teNum, n, mean(durations_sec, 'omitnan'));
        fprintf('  TE%d Mocap: %d trials, mean = %.2fs\n', teNum, sum(~isnan(durations_secMocap)), mean(durations_secMocap, 'omitnan'));
    end
end

save(fullfile(baseFolderPath, 'durations_TE1_TE2.mat'), ...
    'durations_matrix_TE1', 'durations_matrix_TE2', ...
    'durations_matrix_TE1Mocap', 'durations_matrix_TE2Mocap');
fprintf('\nSaved: durations_TE1_TE2.mat\n');

%% COMPARISON BETWEEN TE1 AND TE2
% Remove excluded subjects (columns 6 and 16, i.e. LV09 and LV19 — adjust if needed)
TE1 = durations_matrix_TE1;
TE2 = durations_matrix_TE2;
TE1(:, [6 16]) = [];
TE2(:, [6 16]) = [];
plot_subjects = subjects;
plot_subjects([6 16]) = [];

mean_TE1 = mean(TE1, 1, 'omitnan');
mean_TE2 = mean(TE2, 1, 'omitnan');
nPlot    = numel(plot_subjects);

figure;
bar([mean_TE1' mean_TE2']);
xlabel('Subjects'); ylabel('Mean Trial Duration (s)');
title('Mean Trial Duration: TE1 vs TE2');
legend({'TE1','TE2'}, 'Location','northwest');
xticks(1:nPlot); xticklabels(plot_subjects);

% Normality check on differences
[h_diff, p_diff] = lillietest(mean_TE1 - mean_TE2);
fprintf('\nLillietest on TE1-TE2 differences: h=%d, p=%.4f\n', h_diff, p_diff);

% Paired t-test
validIdx = ~isnan(mean_TE1) & ~isnan(mean_TE2);
[~, pval] = ttest(mean_TE1(validIdx), mean_TE2(validIdx));
fprintf('Paired t-test TE1 vs TE2: p=%.4f\n', pval);
if pval < 0.05, disp('→ Significant difference.');
else,           disp('→ No significant difference.'); end

% Violin plot
Y  = [mean_TE1(:), mean_TE2(:)];
Y  = Y(all(~isnan(Y), 2), :);
figure; hold on;
vp = violinplot(Y);
vp(1).FaceColor = [0.63 0.84 0.97];
vp(2).FaceColor = [0.63 0.65 0.97];
scatter(1 + 0.05*randn(size(Y,1),1), Y(:,1), 40, 'k', 'filled', 'MarkerFaceAlpha', 0.2);
scatter(2 + 0.05*randn(size(Y,1),1), Y(:,2), 40, 'k', 'filled', 'MarkerFaceAlpha', 0.2);
xticklabels({'TE1','TE2'});
ylabel('Mean Trial Duration (s)');
title('Mean Trial Duration per Subject');
box on;