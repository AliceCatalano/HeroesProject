clear; clc; close all;
restoredefaultpath;

addpath '/home/acatalano/Documents/fieldtrip-20241219';
ft_defaults;
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0';
base_path = '/home/acatalano/Desktop/HeroesData';

subjects = {'LV01','LV04', 'LV05', 'LV06', 'LV07', 'LV08', 'LV09', 'LV10', 'LV12', 'LV13', 'LV14', 'LV15', 'LV16','LV17', 'LV18', 'LV19','LV20'};
%subjects =  {'LV04'};
[ALLEEG, EEG, CURRENTSET, ALLCOM] = eeglab;

for i = 1:length(subjects)
    subject = subjects{i};
    eegFilePath = fullfile(base_path, subject, '/RestingState');
    for j=1:2
        %datasetFilename = [subject '_EO1_final_epochs.set'];
        %datasetFilename = [subject '_EO2_final_epochs.set'];
        datasetFilename = sprintf('%s_EO%d_final_epochs.set', subject,j); 
        fullInputPath = fullfile(eegFilePath, datasetFilename);
        disp(['Processing file: ' fullInputPath]);
        
        % Load the EEG data for the current subject
        EEG = pop_loadset('filename', datasetFilename, 'filepath', eegFilePath);
        %[ALLEEG, EEG, CURRENTSET] = pop_newset(ALLEEG, EEG, 0, 'setname', [subject '_EO1_Fieldtrip'], 'gui', 'off');
        [ALLEEG, EEG, CURRENTSET] = pop_newset(ALLEEG, EEG, 0, 'setname', [subject '_EO' j '_Fieldtrip'], 'gui', 'off');
        EEG = eeg_checkset(EEG);
        
        data = eeglab2fieldtrip(EEG, 'preprocessing', 'none');
        
        % Save the FieldTrip data
        %outputFilename = [subject '_EO1_Fieldtrip.mat'];
        outputFilename = sprintf('%s_EO%d_Fieldtrip.set', subject,j);
        outputFilepath = fullfile(eegFilePath, outputFilename);
        save(outputFilepath, 'data');
    end
end
