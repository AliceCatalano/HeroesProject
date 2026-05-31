clear; clc; close all;
restoredefaultpath;

addpath '/home/acatalano/Documents/fieldtrip-20241219';
ft_defaults;
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0';
base_path = '/home/acatalano/Desktop/HeroesData';

%subjects = {'LV04', 'LV05', 'LV06', 'LV07', 'LV08', 'LV09', 'LV10', 'LV12', 'LV13', 'LV14', 'LV15', 'LV16','LV17', 'LV18','LV20'};
subjects =  {'LV04', 'LV05', 'LV06', 'LV07','LV08', 'LV09','LV10', 'LV11','LV12', 'LV14', 'LV15', 'LV16', 'LV17','LV18','LV20'};
[ALLEEG, EEG, CURRENTSET, ALLCOM] = eeglab;

for i = 1:length(subjects)
    subject = subjects{i};
    eegFilePath = fullfile(base_path, subject, 'Elastici');
    for j=1:2
        %datasetFilename = [subject '_EO1_final_epochs.set'];
        %datasetFilename = [subject '_EO2_final_epochs.set'];
        datasetFilename = sprintf('%s_TE%d_final_epochs.set', subject,j);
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
        outputFilename =sprintf('%s_TE%d_Fieldtrip.mat', subject,j);
        outputFilepath = fullfile(eegFilePath, outputFilename);
        save(outputFilepath, 'data');
    end
end
