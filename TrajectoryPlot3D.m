clear; clc; close all;

% Configuration
baseFolderPath = '/home/acatalano/Desktop/HeroesData';
subjects = {'LV01','LV05','LV07','LV08','LV10','LV11','LV12','LV13','LV14','LV15','LV16','LV17','LV18','LV19','LV20'};%,'LV04','LV06','LV09',

% Trial structure constants
max_trials = 50;
numTrialsPerLevel = 10;
numLevels = 5;

% =====================================================
% INITIALIZATION
% =====================================================
nSubjects = numel(subjects);

% Storage: Each row is a trial (1-50), each column is a subject
smoothness_matrix = NaN(max_trials, nSubjects);

% Storage by level: cell array with 5 cells, each [10 x nSubjects]
smoothness_by_level = cell(numLevels, 1);
for lvl = 1:numLevels
    smoothness_by_level{lvl} = NaN(numTrialsPerLevel, nSubjects);
end

smoothness_struct = struct();

fprintf('\n===== 3D MOVEMENT SMOOTHNESS ANALYSIS =====\n');
fprintf('Base folder: %s\n', baseFolderPath);
fprintf('Number of subjects: %d\n', nSubjects);
fprintf('Expected trials per subject: %d (5 levels × 10 trials)\n\n', max_trials);

% =====================================================
% SUBJECT LOOP
% =====================================================
for iSub = 1:nSubjects
    subject = subjects{iSub};
    fprintf('>>> Processing subject: %s [%d/%d]\n', subject, iSub, nSubjects);
    
    % Path to this subject's EEG data (for reference)
    subject_eeg_path = fullfile(baseFolderPath, subject);
    
    % Path to mocap data
    subject_mocap_path = fullfile(baseFolderPath, subject, 'MocapData');
    
    if ~isfolder(subject_mocap_path)
        fprintf('  [!] MocapData folder not found for %s, skipping...\n\n', subject);
        continue;
    end
    
    trial_smoothness = NaN(max_trials, 1); % preallocate for 50 trials
    trial_counter = 0; % global trial counter across all levels
    
    % =====================================================
    % LEVEL LOOP (1-5)
    % =====================================================
    for lvl = 1:numLevels
        level_path = fullfile(subject_mocap_path, sprintf('Level%d', lvl));
        
        if ~isfolder(level_path)
            fprintf('  [!] Level%d folder not found, skipping level...\n', lvl);
            continue;
        end
        
        % Find all motiondata files in this level
        fileList = dir(fullfile(level_path, 'motiondata_Rep*.txt'));
        
        if isempty(fileList)
            fprintf('  [!] No motion files found in Level%d\n', lvl);
            continue;
        end
        
        fprintf('  Level %d: Found %d motion files\n', lvl, numel(fileList));
        
        % =====================================================
        % TRIAL LOOP (within each level)
        % =====================================================
        for k = 1:numel(fileList)
            trial_counter = trial_counter + 1;
            filePath = fullfile(level_path, fileList(k).name);
            
            try
                % Read motion data
                T = readtable(filePath, 'VariableNamingRule', 'preserve');
                
                % ---- Extract position columns ----
                % Try different column name variations
                if all(ismember({'PosThimb_R_X','PosThimb_R_Y','PosThimb_R_Z'}, T.Properties.VariableNames))
                    x = T.PosThimb_R_X;
                    y = T.PosThimb_R_Y;
                    z = T.PosThimb_R_Z;
                elseif all(ismember({'X','Y','Z'}, T.Properties.VariableNames))
                    x = T.X;
                    y = T.Y;
                    z = T.Z;
                else
                    warning('  [!] Missing position columns in %s', fileList(k).name);
                    fprintf('      Available columns: %s\n', strjoin(T.Properties.VariableNames, ', '));
                    continue;
                end
                
                % Remove NaN values
                validIdx = ~isnan(x) & ~isnan(y) & ~isnan(z);
                x = x(validIdx);
                y = y(validIdx);
                z = z(validIdx);
                
                if length(x) < 3
                    warning('  [!] Insufficient data points in %s', fileList(k).name);
                    continue;
                end
                
                % ---- Compute velocity magnitude ----
                vel_x = gradient(x);
                vel_y = gradient(y);
                vel_z = gradient(z);
                velMag = sqrt(vel_x.^2 + vel_y.^2 + vel_z.^2);
                
                % ---- Estimate sampling rate ----
                if ismember('CumulativeTimeDifferenceInSeconds', T.Properties.VariableNames)
                    time = T.CumulativeTimeDifferenceInSeconds(validIdx);
                    dt = diff(time);
                    fs = 1 / mean(dt(dt > 0), 'omitnan');
                else
                    fs = 100; % fallback sampling rate
                end
                
                % ---- Compute smoothness (Spectral Arc Length) ----
                smoothness = spectralArcLength(velMag, fs);
                
                % Store in global trial array
                trial_smoothness(trial_counter) = smoothness;
                
                % Store in main matrix
                smoothness_matrix(trial_counter, iSub) = smoothness;
                
                % Store in level-specific matrix
                trial_in_level = mod(trial_counter - 1, numTrialsPerLevel) + 1;
                smoothness_by_level{lvl}(trial_in_level, iSub) = smoothness;
                
                fprintf('    Trial %02d (L%d-Rep%d): %s → SAL = %.4f\n', ...
                    trial_counter, lvl, k, fileList(k).name, smoothness);
                
            catch ME
                fprintf('    [ERROR] Trial %02d: %s - %s\n', trial_counter, fileList(k).name, ME.message);
                continue;
            end
        end
    end
    
    % =====================================================
    % STORE SUBJECT RESULTS
    % =====================================================
    smoothness_struct.(subject) = trial_smoothness;
    
    valid_trials = ~isnan(trial_smoothness);
    fprintf('  ✅ Subject %s complete: %d/%d trials processed | Mean SAL = %.4f\n\n', ...
        subject, sum(valid_trials), max_trials, mean(trial_smoothness(valid_trials)));
end

fprintf('===== ANALYSIS COMPLETE =====\n\n');

% =====================================================
% STATISTICS BY LEVEL
% =====================================================
fprintf('===============================================\n');
fprintf('SMOOTHNESS BY DIFFICULTY LEVEL\n');
fprintf('===============================================\n\n');

mean_smoothness_by_level = NaN(numLevels, 1);
std_smoothness_by_level = NaN(numLevels, 1);

for lvl = 1:numLevels
    level_data = smoothness_by_level{lvl}(:);
    level_data = level_data(~isnan(level_data));
    
    if ~isempty(level_data)
        mean_smoothness_by_level(lvl) = mean(level_data);
        std_smoothness_by_level(lvl) = std(level_data);
        
        fprintf('Level %d (Trials %2d-%2d): Mean = %7.4f, Std = %7.4f, N = %3d\n', ...
            lvl, (lvl-1)*numTrialsPerLevel+1, lvl*numTrialsPerLevel, ...
            mean_smoothness_by_level(lvl), std_smoothness_by_level(lvl), length(level_data));
    end
end

% =====================================================
% VISUALIZATION
% =====================================================

% --- Plot 1: Smoothness across all trials (colored by subject) ---
figure('Position', [100 100 1200 600]);
hold on;
colors = hsv(nSubjects);
for iSub = 1:nSubjects
    validTrials = ~isnan(smoothness_matrix(:, iSub));
    plot(find(validTrials), smoothness_matrix(validTrials, iSub), 'o-', ...
        'Color', colors(iSub,:), 'DisplayName', subjects{iSub}, ...
        'LineWidth', 1.5, 'MarkerSize', 4);
end

% Add vertical lines to separate levels
for lvl = 1:numLevels-1
    xline(lvl * numTrialsPerLevel + 0.5, '--', 'Color', [0.5 0.5 0.5], 'LineWidth', 1.5, 'Alpha', 0.5);
end

xlabel('Trial Number', 'FontSize', 12);
ylabel('Smoothness (Spectral Arc Length)', 'FontSize', 12);
title('3D Movement Smoothness Across All Trials', 'FontSize', 14);
legend('Location','bestoutside', 'NumColumns', 2);
grid on;
xlim([0 max_trials+1]);
hold off;

% --- Plot 2: Mean smoothness per trial (across subjects) ---
figure('Position', [100 100 1000 500]);
mean_smoothness_per_trial = mean(smoothness_matrix, 2, 'omitnan');
bar(1:max_trials, mean_smoothness_per_trial, 'FaceColor', [0.3 0.6 0.9], 'EdgeColor', 'none');
hold on;

% Add level separators
for lvl = 1:numLevels-1
    xline(lvl * numTrialsPerLevel + 0.5, '--', 'Color', [0.5 0.5 0.5], 'LineWidth', 1.5);
end

% Overall mean line
yline(mean(mean_smoothness_per_trial, 'omitnan'), 'k--', 'LineWidth', 2, 'DisplayName', 'Overall Mean');

xlabel('Trial Number', 'FontSize', 12);
ylabel('Mean Smoothness (SAL)', 'FontSize', 12);
title('Mean Movement Smoothness per Trial (All Subjects)', 'FontSize', 14);
grid on;
legend('Location', 'best');
xlim([0 max_trials+1]);
hold off;

% --- Plot 3: Boxplot by difficulty level ---
figure('Position', [100 100 800 600]);
level_data = [];
level_labels = [];
for lvl = 1:numLevels
    data = smoothness_by_level{lvl}(:);
    level_data = [level_data; data(~isnan(data))];
    level_labels = [level_labels; repmat(lvl, sum(~isnan(data)), 1)];
end

boxplot(level_data, level_labels, 'Labels', arrayfun(@(x) sprintf('Level %d', x), 1:numLevels, 'UniformOutput', false));
xlabel('Difficulty Level', 'FontSize', 12);
ylabel('Smoothness (SAL)', 'FontSize', 12);
title('Movement Smoothness Distribution by Difficulty Level', 'FontSize', 14);
grid on;

% --- Plot 4: Smoothness trend across levels ---
figure('Position', [100 100 800 500]);
errorbar(1:numLevels, mean_smoothness_by_level, std_smoothness_by_level, ...
    'o-', 'LineWidth', 2, 'MarkerSize', 10, 'MarkerFaceColor', [0.8 0.2 0.2], 'Color', [0.8 0.2 0.2]);
xlabel('Difficulty Level', 'FontSize', 12);
ylabel('Mean Smoothness (SAL)', 'FontSize', 12);
title('Smoothness Trend Across Difficulty Levels', 'FontSize', 14);
xticks(1:numLevels);
grid on;

% --- Plot 5: Subject comparison (boxplot) ---
figure('Position', [100 100 1200 600]);
boxplot(smoothness_matrix, 'Labels', subjects, 'Colors', [0.3 0.6 0.9]);
xlabel('Subject', 'FontSize', 12);
ylabel('Smoothness (SAL)', 'FontSize', 12);
title('Movement Smoothness Distribution by Subject', 'FontSize', 14);
grid on;
xtickangle(45);

% =====================================================
% SUMMARY TABLE
% =====================================================
fprintf('\n===============================================\n');
fprintf('SUMMARY BY SUBJECT\n');
fprintf('===============================================\n');

meanSmoothnessPerSubject = mean(smoothness_matrix, 1, 'omitnan')';
stdSmoothnessPerSubject = std(smoothness_matrix, 0, 1, 'omitnan')';
nValidTrialsPerSubject = sum(~isnan(smoothness_matrix), 1)';

T_summary = table(subjects', meanSmoothnessPerSubject, stdSmoothnessPerSubject, nValidTrialsPerSubject, ...
    'VariableNames', {'Subject', 'Mean_SAL', 'Std_SAL', 'N_Trials'});
disp(T_summary);

fprintf('\n✅ Analysis complete!\n');
fprintf('Results stored in:\n');
fprintf('  - smoothness_matrix [%d × %d] (trials × subjects)\n', max_trials, nSubjects);
fprintf('  - smoothness_by_level {%d cells} (level-specific data)\n', numLevels);
fprintf('  - smoothness_struct (per-subject arrays)\n\n');

%% =========================
% SAVE ALL FIGURES (robust version)
% =========================
outputDir = '/home/acatalano/Desktop/HeroesProject/Images/Behavioural';
if ~exist(outputDir, 'dir')
    mkdir(outputDir);
end

figHandles = findall(0, 'Type', 'figure');

for i = 1:length(figHandles)
    fig = figHandles(i);
    figure(fig);
    
    figNamePNG = sprintf('Figure_%02d.png', i);
    figNameFIG = sprintf('Figure_%02d.fig', i);

    % Use exportgraphics (more robust, no paper size issues)
    exportgraphics(fig, fullfile(outputDir, figNamePNG), 'Resolution', 150);
    
    % Optional MATLAB figure format
    savefig(fig, fullfile(outputDir, figNameFIG));
end

disp(['✅ All figures saved successfully in: ' outputDir]);
