clear, clc, close all
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'

[ALLEEG, EEG, CURRENTSET, ALLCOM] = eeglab;

% Load initial dataset
subject = input('Enter the subject name (e.g., LV#): ', 's');
datasetFilename = [subject '_EO_ICA.set'];
baseFolderPath = '/home/acatalano/Desktop/HeroesData';
datasetPath = fullfile(baseFolderPath, subject, '/RestingState');
EEG = pop_loadset('filename', datasetFilename, 'filepath', datasetPath);

% Store the loaded dataset
[ALLEEG, EEG, CURRENTSET] = eeg_store(ALLEEG, EEG, 0);

% Ask for components to remove
compToRemove = input('Enter the components to remove (e.g., [1 6 13]): ');

% Remove specified ICA components
EEG = pop_subcomp( EEG, compToRemove, 0);
EEG = eeg_checkset( EEG );
EEG = pop_reref( EEG, []);
EEG = pop_saveset( EEG, 'filename', [ subject, '_EO_rejComp.set'], 'filepath', datasetPath);
eeglab redraw;
% Plot the spectrum and ask for user validation
figure; pop_spectopo(EEG, 1, [0 870448.0068], 'EEG', 'freq', [3 6 12 20], 'freqrange',[2 40], 'electrodes','off');
validSpectrum = input('Is the spectrum valid? Yes (1) or No (0): ');

% Check user response
if ~validSpectrum
    fprintf('Spectrum not valid. ');
    interpolate = input('Enter channels to interpolate (e.g., [1 2 5]): ');
    EEG = pop_interp(EEG, EEG.chanlocs(interpolate), 'spherical');
    figure; pop_spectopo(EEG, 1, [0 870448.0068], 'EEG', 'freq', [3 6 12 20], 'freqrange',[2 40], 'electrodes','off');
    
end

% Load full dataset with all channels
EEG_full = pop_loadset('filename', 'LV04_downS_filt.set', 'filepath', '/home/acatalano/Desktop/HeroesData/LV04');
eeglab redraw;
% Interpolate
channelsToInterpolate = input('Enter channels to interpolate (e.g., [1 2 5]): ');
EEG = pop_interp(EEG, EEG_full.chanlocs(channelsToInterpolate), 'spherical');

% Rereference
% Save the dataset with subject ID in the file name
EEG = pop_saveset( EEG, 'filename', [subject, '_EO_final.set'], 'filepath', datasetPath);

boundary_idx = find(strcmp({EEG.event.code}, 'New Segment'), 1, 'last');
split_point = EEG.event(boundary_idx).latency;

EEG1 = pop_select(EEG, 'point', [1 split_point]);
EEG2 = pop_select(EEG, 'point', [split_point+1 EEG.pnts]);
% Plot the final spectrum
fig1 = figure; pop_spectopo(EEG1, 1, [0 870448.0068], 'EEG', 'freq', [2 6 12 20], 'freqrange',[2 40], 'electrodes','off');
title('EO1');
fig2 = figure; pop_spectopo(EEG2, 2, [0 870448.0068], 'EEG', 'freq', [2 6 12 20], 'freqrange',[2 40], 'electrodes','off');
title('EO2');

validSpectrum = input('Is the spectrum valid? Yes (1) or No (0): ');

% Check user response
if ~validSpectrum
    fprintf('Spectrum not valid. Exiting...\n');
    channelsToInterpolate = input('Enter channels to interpolate (e.g., [1 2 5]): ');
    category = input('Enter the category of the EEG: ', 's'); 
    nameeeg = ['EEG', category];
    if nameeeg == 'EEG1'
        EEG1 = pop_interp(EEG1, EEG.chanlocs(channelsToInterpolate), 'spherical');
        figure; pop_spectopo(EEG1, 1, [0 870448.0068], 'EEG', 'freq', [3 6 12 20], 'freqrange',[2 40], 'electrodes','off');title('EO1');
    elseif nameeeg == 'EEG2'
        EEG2 = pop_interp(EEG2, EEG2.chanlocs(channelsToInterpolate), 'spherical');
        figure; pop_spectopo(EEG2, 1, [0 870448.0068], 'EEG', 'freq', [3 6 12 20], 'freqrange',[2 40], 'electrodes','off');title('EO2');
    end
end

% Ask for subject ID
% Save the dataset with subject ID in the file name
EEG1 = pop_saveset( EEG1, 'filename', [subject, '_EO1_final.set'], 'filepath', datasetPath);
EEG2 = pop_saveset( EEG2, 'filename', [subject, '_EO2_final.set'], 'filepath', datasetPath);


%%
% subject = input('Enter the subject name (e.g., LV#): ', 's');
% 
% baseFolderPath = '/home/acatalano/Desktop/HeroesData';
% datasetPath = fullfile(baseFolderPath, subject, '/RestingState');
% datasetFilename1 = [subject '_EO1_final.set'];
% EEG1 = pop_loadset('filename', datasetFilename1, 'filepath', datasetPath);
% datasetFilename2 = [subject '_EO2_final.set'];
% EEG2 = pop_loadset('filename', datasetFilename2, 'filepath', datasetPath);
% 
% fig1 = figure; pop_spectopo(EEG1, 1, [0 870448.0068], 'EEG', 'freq', [2 6 12 20], 'freqrange',[2 40], 'electrodes','off');
% title('EO1');set(fig1, 'PaperPositionMode', 'auto');
% fig2 = figure; pop_spectopo(EEG2, 2, [0 870448.0068], 'EEG', 'freq', [2 6 12 20], 'freqrange',[2 40], 'electrodes','off');
% title('EO2');set(fig2, 'PaperPositionMode', 'auto'); 
%   % Set PaperPositionMode property
% 
% saveas(fig1, fullfile(datasetPath, [subject '_EO1_finalSpectrum.png']));
%  % Set PaperPositionMode property
% 
% saveas(fig2, fullfile(datasetPath, [subject '_EO2_finalSpectrum.png']));
% 
%fprintf('Process completed and data saved.\n');
%fprintf('Process completed and data saved.\n');