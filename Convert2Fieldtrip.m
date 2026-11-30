clear; clc; close all;
restoredefaultpath;
addpath '/home/acatalano/Documents/MATLAB/fieldtrip-20250106';
ft_defaults;
addpath '/home/acatalano/Matlab/eeglab_current/eeglab2026.0.0';
eeglab;
base_path = '/home/acatalano/Desktop/HeroesData';
% exclusi da test elastici'LV01',LV09 manca TE2:'LV19'
subjects = {'LV04', 'LV05', 'LV06', 'LV07','LV08','LV10','LV11','LV12', 'LV14', 'LV15', 'LV16', 'LV17','LV18','LV20'};
%subjects = {'LV18'};
[ALLEEG, EEG, CURRENTSET, ALLCOM] = eeglab;

for i = 1:length(subjects)
    subject = subjects{i};
    eegFilePath = fullfile(base_path, subject, 'Elastici');

    %datasetFilename = [subject '_EO1_final_epochs.set'];
    %datasetFilename = [subject '_EO2_final_epochs.set'];
    datasetFilename = sprintf('%s_TE2_final_epochs.set', subject);
    fullInputPath = fullfile(eegFilePath, datasetFilename);
    disp(['Processing file: ' fullInputPath]);

    % Load the EEG data for the current subject
    EEG = pop_loadset('filename', datasetFilename, 'filepath', eegFilePath);
    [ALLEEG, EEG, CURRENTSET] = pop_newset(ALLEEG, EEG, 0, 'setname', [subject '_Fieldtrip'], 'gui', 'off');
    EEG = eeg_checkset(EEG);

    data = eeglab2fieldtrip(EEG, 'preprocessing', 'none');

    % Save the FieldTrip data
    %outputFilename = [subject '_EO1_Fieldtrip.mat'];
    %outputFilename = [subject '_EO2_Fieldtrip.mat'];
    outputFilename =sprintf('%s_TE2_Fieldtrip.mat', subject);
    outputFilepath = fullfile(eegFilePath, outputFilename);
    save(outputFilepath, 'data');

end
