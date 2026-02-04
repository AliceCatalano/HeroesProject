addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'

eeglab;

baseFolderPath = '/home/acatalano/Desktop/HeroesData';
subjects = {'LV06'}; 

for i = 1:length(subjects)
    subject = subjects{i};

    eegFilePath = fullfile(baseFolderPath, subject);
    datasetFilename = [subject '_final.set'];
    
    EEG = pop_loadset('filename', datasetFilename, 'filepath', eegFilePath);
    figure; pop_spectopo(EEG, 1, [0 870448.0068], 'EEG', 'freq', [3 6 12 20], 'freqrange',[2 40], 'electrodes','off');
    title(['Spettro ' subject]);
    saveas(figure, [subject '_finalSpectrum.jpg']);
    %close figure;
end 