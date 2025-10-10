 
% clear; clc; close all;
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab;
baseFolderPath = '/home/acatalano/Desktop/HeroesData';
subjects = {'LV01','LV04','LV05', 'LV06', 'LV07', 'LV08', 'LV09', 'LV10', 'LV11', 'LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV17', 'LV18', 'LV19', 'LV20'};

subjects = {'LV01'};
max_trials = 50;

nSubjects = numel(subjects);
durations_matrix = NaN(max_trials, nSubjects);
Ts2bound_struct = struct();

for i = 1:nSubjects
    subject = subjects{1};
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
