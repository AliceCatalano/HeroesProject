close all; clear;
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab;
imagepath = '/home/acatalano/Desktop/HeroesData/Training';
baseFolderPath = '/home/acatalano/Desktop/HeroesData';
subjects = {'LV01','LV04','LV05', 'LV06', 'LV07', 'LV08', 'LV09', 'LV10', 'LV11', 'LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV17', 'LV18', 'LV19', 'LV20'};

for i = 1:length(subjects)
    subject = subjects{i};

    eegFilePath = fullfile(baseFolderPath, subject);
    datasetFilename = [subject '_final.set'];
    
    EEG = pop_loadset('filename', datasetFilename, 'filepath', eegFilePath);
    fig=figure; pop_spectopo(EEG, 1, [0 870448.0068], 'EEG', 'freq', [6 12 20 30], 'freqrange',[2 40], 'electrodes','off');
    title(['Spettro ' subject]);
    saveas(fig,fullfile(imagepath, [subject '_finalSpectrum.jpg']) );
   
end 