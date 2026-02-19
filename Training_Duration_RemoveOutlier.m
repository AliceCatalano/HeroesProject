clear; clc; close all;
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab;
baseFolderPath = '/home/acatalano/Desktop/HeroesData';
subjects = {'LV01','LV04','LV05', 'LV06', 'LV07', 'LV08', 'LV09', 'LV10', 'LV11', 'LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV17', 'LV18', 'LV19', 'LV20'};

%subjects = {'LV17'};
max_trials = 50;

nSubjects = numel(subjects);
durations_matrix = NaN(max_trials, nSubjects);
Ts2bound_struct = struct();

for i = 1:nSubjects
    subject = subjects{i};
    eegFilePath = fullfile(baseFolderPath, subject);
    datasetFilename = [subject '_final.set'];

    EEG = pop_loadset('filename', datasetFilename, 'filepath', eegFilePath);
    events = EEG.event;
    fs = EEG.srate;

    durations_sec = [];
    Ts2bound_times = [];

    % --- Loop through events
    for evIdx = 1:length(events)
        
        if contains(events(evIdx).code, 'Ts')
            Ts_latency = events(evIdx).latency;
            if contains(subject, 'LV13') && evIdx ==79 
                disp(["skip event "  evIdx])
                continue;
            elseif contains(subject, 'LV17') && evIdx ==106 
                disp(["skip event "  evIdx])
                continue;
            end
            disp(["the id " evIdx " with code " events(evIdx).code])
            for nextIdx = evIdx+1:length(events)
                % Check if it's a boundary event (EEGLAB marks boundaries with empty code)
                if isempty(events(nextIdx).code)
                    disp(["the id " nextIdx " with code " EEG.event(nextIdx).code " is boundary event"])
                    durBound = (events(nextIdx).latency - events(evIdx).latency) / fs;
                    Ts2bound_times(end+1,1) = durBound; %#ok<AGROW>
                end

                % Check for end-of-trial markers
                if isfield(events(nextIdx), 'code') && ...
                        (contains(events(nextIdx).code, 'Te') || ...
                         contains(events(nextIdx).code, 'Response') || ...
                         contains(events(nextIdx).code, 'L'))
                    disp(["the id " nextIdx " with code " events(nextIdx).code " is the final event"])
                    dur = (events(nextIdx).latency - events(evIdx).latency) / fs;
                    durations_sec(end+1,1) = dur; %#ok<AGROW>
                    break;
                end
            end
        end
    end

    % --- Save per-subject results ---
    % Store trial durations into matrix
    nTrials = length(durations_sec);
    durations_matrix(1:nTrials, i) = durations_sec;

    % Store Ts2bound_times in struct for each subject
    Ts2bound_struct.(subject) = Ts2bound_times;

    % Optional: display summary
    fprintf('Subject %s: %d trials, mean duration = %.2fs\n', subject, nTrials, mean(durations_sec, 'omitnan'));
end
save(fullfile(baseFolderPath, '20durations_struct.mat'), 'durations_matrix');
% --- Example of post-analysis ---
% Compute min Ts→boundary time per subject
subject_names = fieldnames(Ts2bound_struct);
min_Ts2bound = NaN(nSubjects,1);

for i = 1:nSubjects
    subj = subject_names{i};
    if ~isempty(Ts2bound_struct.(subj))
        min_Ts2bound(i) = min(Ts2bound_struct.(subj));
    end
end

% Display summary
T = table(subjects', min_Ts2bound, 'VariableNames', {'Subject','Min_Ts2Boundary_sec'});
disp(T);
%% =========================
% OUTLIER DETECTION & PLOT
% =========================
load('/home/acatalano/Desktop/HeroesData/20durations_struct.mat');
subjects = {'LV01','LV04','LV05', 'LV06', 'LV07', 'LV08', 'LV09', 'LV10', 'LV11', 'LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV17', 'LV18', 'LV19', 'LV20'};

threshold = 180; % duration threshold in seconds
[max_trials, nSubjects] = size(durations_matrix);

% 1. Automatic outlier detection
auto_outliers = durations_matrix > threshold;

% 2. Manual (hardcoded) outliers
% Create a structure that maps subject names to trial indices
manual_outliers = struct();
manual_outliers.LV08 = [12, 16, 17, 45];  % example: mark trials 3, 7, 15 for LV01
manual_outliers.LV12 = [25];
manual_outliers.LV13 = [16, 36];
manual_outliers.LV14 = [15, 43];
manual_outliers.LV15 = [16, 17, 27, 39, 43];
manual_outliers.LV16 = [25, 28, 33];
manual_outliers.LV18 = [1, 44];
manual_outliers.LV19 = [36];
manual_outliers.LV20 = [29];
% Add more as needed...

% Initialize full mask
final_outliers = auto_outliers;

% Apply manual overrides
subject_list = subjects;
for i = 1:nSubjects
    subj = subject_list{i};
    if isfield(manual_outliers, subj)
        trial_ids = manual_outliers.(subj);
        % Mark manually chosen trials as outliers
        final_outliers(trial_ids, i) = true;
    end
end

% 3. Scatter plot visualization
figure;
hold on;
for i = 1:nSubjects
    % Get trial indices
    y = (1:max_trials)';
    x = repmat(i, max_trials, 1);
    
    % Normal vs outlier
    %normal_trials = durations_matrix(:, i) <= threshold & ~final_outliers(:, i);
    %scatter(x(normal_trials), y(normal_trials), 30, [0.7 0.7 0.7], 'filled'); % gray
    
    outlier_trials = final_outliers(:, i);
    scatter(x(outlier_trials), y(outlier_trials), 40, 'r', 'filled'); % red
end
hold off;

xticks(1:nSubjects);
xticklabels(subject_list);
xlabel('Subjects');
ylabel('Trial number');
title('Outlier Trials per Subject');
grid on;
set(gca, 'YDir', 'reverse'); % optional: top-to-bottom trial numbering

%%
nSkippedPerTrial = sum(final_outliers, 2, 'omitnan');

% Create bar plot
figure;
bar(1:max_trials, nSkippedPerTrial, 'FaceColor', [0.8 0.2 0.2], 'EdgeColor', 'none'); hold on;
yMean = mean(nSkippedPerTrial, 'omitnan');
plot([1, max_trials], [yMean, yMean], 'k--', 'LineWidth', 1.5);
xlabel('Trial Number');
ylabel('Number of Outliers');
title('Number of Subjects taking too much time Each Trial');
grid on;
xlim([0, max_trials + 1]);
ylim([0, nSubjects + 1]);
xticks([0 10 20 30 40 50])
xticklabels({'Liv 1','Liv 2','Liv 3','Liv 4','Liv 5', 'end'})
% Optionally add text labels above bars
text(1:max_trials, nSkippedPerTrial + 0.2, string(nSkippedPerTrial), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 8);

%% =========================
% MEAN TRIAL DURATION (EXCLUDING OUTLIERS)
% =========================

% Copy durations and set outliers to NaN
durations_no_outliers = durations_matrix;
durations_no_outliers(final_outliers) = NaN;

% Compute mean and std duration per trial (ignore NaNs)
mean_duration_per_trial = mean(durations_no_outliers, 2, 'omitnan');
mean_std_per_trial  = std(durations_no_outliers, 0, 2, 'omitnan');

% Define number of levels and trials per level
trials_per_level = 10; % change this to match your data
num_levels = ceil(max_trials / trials_per_level);

% Create color map for levels
colors = lines(num_levels); % distinct colors

% Create new figure
figure;
hold on;

% Plot each level separately with spacing
spacing = 2; % space between levels
x_positions = [];

for lvl = 1:num_levels
    % Determine trials belonging to this level
    start_idx = (lvl - 1) * trials_per_level + 1;
    end_idx = min(lvl * trials_per_level, max_trials);
    trials = start_idx:end_idx;

    % Shift x positions for spacing
    x_vals = trials + (lvl - 1) * spacing;
    x_positions = [x_positions, x_vals];

    % Plot with error bars (mean ± std)
    errorbar(x_vals, mean_duration_per_trial(trials), mean_std_per_trial(trials), ...
        'o', 'Color', colors(lvl,:), 'MarkerFaceColor', colors(lvl,:), ...
        'MarkerEdgeColor', 'k', 'CapSize', 6, 'LineWidth', 1.5);
end

% Add global mean line
yMeanAll = mean(mean_duration_per_trial, 'omitnan');
plot([min(x_positions), max(x_positions)], [yMeanAll, yMeanAll], 'k--', 'LineWidth', 1);

% Formatting
xlabel('Trial Number');
ylabel('Mean Duration (s)');
title('Mean Trial Duration (Excluding Outliers)');
grid off;

% X ticks for levels
level_centers = (1:num_levels) * (trials_per_level + spacing/2);
xticks(level_centers);
xticklabels(arrayfun(@(x) sprintf('Liv %d', x), 1:num_levels, 'UniformOutput', false));

legend({'Global mean', 'Mean ± STD per level'}, 'Location','best');
hold off;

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
    
    figNamePNG = sprintf('TrialDur_Figure_%02d.png', i);
    figNameFIG = sprintf('TrialDur_Figure_%02d.fig', i);

    % Use exportgraphics (more robust, no paper size issues)
    exportgraphics(fig, fullfile(outputDir, figNamePNG), 'Resolution', 150);
    
    % Optional MATLAB figure format
    savefig(fig, fullfile(outputDir, figNameFIG));
end

disp(['All figures saved successfully in: ' outputDir]);

%% =========================
% SUBJECT SUMMARY TABLE
% =========================

nSubjects = numel(subjects);

Outliers_n  = NaN(nSubjects,1);
Skipped_n   = NaN(nSubjects,1);
Total_skip  = NaN(nSubjects,1);
Mean_with   = NaN(nSubjects,1);
Mean_without= NaN(nSubjects,1);
Min_Ts2B    = NaN(nSubjects,1);
First_Ts2B  = NaN(nSubjects,1);

for i = 1:nSubjects
    
    subj = subjects{i};
    
    % Outliers
    Outliers_n(i) = sum(final_outliers(:,i),'omitnan');
    
    % Skipped (missing durations)
    Skipped_n(i) = sum(isnan(durations_matrix(:,i)));
    
    % Total skipped
    Total_skip(i) = sum(final_outliers(:,i) | isnan(durations_matrix(:,i)));
    
    % Means
    Mean_with(i)    = mean(durations_matrix(:,i),'omitnan');
    Mean_without(i) = mean(durations_no_outliers(:,i),'omitnan');
    
    % Ts → boundary metrics
    if isfield(Ts2bound_struct,subj) && ~isempty(Ts2bound_struct.(subj))
        Min_Ts2B(i)   = min(Ts2bound_struct.(subj));
        First_Ts2B(i) = Ts2bound_struct.(subj)(1);
    end
end

% Build table
SummaryTable = table( ...
    subjects', ...
    Outliers_n, ...
    Skipped_n, ...
    Total_skip, ...
    Mean_with, ...
    Mean_without, ...
    Min_Ts2B, ...
    First_Ts2B, ...
    'VariableNames', { ...
    'Subject', ...
    'Outliers_time_number', ...
    'Skipped', ...
    'Total_trial_skipped', ...
    'Mean_duration_with_outlier', ...
    'Mean_duration_without_outlier', ...
    'Min_Ts2Boundary_sec', ...
    'Time_Ts_first_boundary'});

disp(SummaryTable)