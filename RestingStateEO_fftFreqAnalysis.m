clear, clc, close all
restoredefaultpath;
addpath '/home/acatalano/Documents/fieldtrip-20241219';
ft_defaults;
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0';
eeglab;

%subjects = {'LV01','LC04', 'LV05', 'LV06', 'LV07', 'LV08', 'LV09', 'LV10', 'LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV18', 'LV19','LV20'};
subjects = {'LV01'};
base_path = '/home/acatalano/Desktop/HeroesData';
images_path = '/home/Desktop/HeroesData/RestingStateFFT';

conditions = {'EO1', 'EO2'};

for i = 1:length(subjects)
    subject = subjects{i};
    eegFilePath = fullfile(base_path, subject, '/RestingState');
    datasetFilename = [subject '_EO1_final.set'];
    EEG = pop_loadset('filename', datasetFilename, 'filepath', eegFilePath);


end