clear; clc; close all;
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab;

baseFolderPath = '/home/acatalano/Desktop/HeroesData';

subjects = {'LV17'}; %{'LV01','LV04','LV05', 'LV06', 'LV07', 'LV08', 'LV09', 'LV10', 'LV11', 'LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV17', 'LV18', 'LV19'}; 

max_duration_sec = 180; % 3 minutes
max_trials = 50;        
nSubjects = numel(subjects);

durations_matrix = NaN(max_trials, nSubjects);

for i = 1:nSubjects
    subject = subjects{i};

    eegFilePath = fullfile(baseFolderPath, subject);
    datasetFilename = [subject '_downS_filt.set'];
    
    EEG = pop_loadset('filename', datasetFilename, 'filepath', eegFilePath);
    events = EEG.urevent;
    fs = EEG.srate;
    
    durations_sec = [];
    trial_latencies = []; % store [start end] in samples
    EEG.urevent(96).type = 'boundary';
    EEG.urevent(96).code = [];
    for evIdx = 1:length(events)
        if ischar(events(evIdx).code) && contains(events(evIdx).code, 'Ts')
            for nextIdx = evIdx+1:length(events)
                if ischar(events(nextIdx).code) && ...
                   (contains(events(nextIdx).code, 'Te') || ...
                    contains(events(nextIdx).code, 'Response')|| ...
                    contains(events(nextIdx).code, 'L'))
                    if(evIdx==96 &&nextIdx ==101)
                       a=1;
                    else
                        nextIdx
                        evIdx
                        dur = (events(nextIdx).latency - events(evIdx).latency) / fs;
                    end
                    durations_sec(end+1, 1) = dur; %#ok<AGROW>
                    trial_latencies(end+1, :) = [events(evIdx).latency events(nextIdx).latency]; %#ok<AGROW>
                    break;
                end
            end
        end
    end
    
    % Fill durations matrix
    nTrials = min(length(durations_sec), max_trials);
    durations_matrix(1:nTrials, i) = durations_sec(1:nTrials);
    
    % Identify trials > 3 min
    tooLongIdx = find(durations_sec > max_duration_sec);
    if ~isempty(tooLongIdx)
        fprintf('Subject %s: Removing %d trial(s) longer than 3 min.\n', ...
                 subject, numel(tooLongIdx));
        
        % Convert sample latencies to EEGLAB time in seconds
        %rm_intervals_sec = (trial_latencies(tooLongIdx, :) - 1) / fs;
        %EEG = eeg_eegrej(EEG, trial_latencies(tooLongIdx, :));
        
        % Save cleaned dataset
        %cleanedFilename = [subject '_downS_filt_clean.set'];
        %EEG = pop_saveset(EEG, 'filename', cleanedFilename, 'filepath', eegFilePath);
    end
end    

% Save durations struct for reference
durations_struct.trials = durations_matrix;
durations_struct.subject_names = subjects;
%save(fullfile(baseFolderPath, '20durations_struct.mat'), 'durations_struct');
