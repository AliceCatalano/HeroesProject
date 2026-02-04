%code to run after ICA
close all; clear;
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
[ALLEEG, EEG, CURRENTSET, ALLCOM] = eeglab;

% Load initial dataset
subject = input('Enter the subject name (e.g., LV#): ', 's');
datasetFilename = input('Enter the dataset filename (e.g., LV#_TE_ICA.set): ', 's');
datasetPath = ['/home/acatalano/Desktop/HeroesData/LV', subject, '/Elastici'];

%%
EEG = pop_loadset('filename', datasetFilename, 'filepath', datasetPath);
%EEG = pop_loadset('filename', '04_ICA.set', 'filepath', 'C:\Users\pesci\Desktop\EEGset');

% Store the loaded dataset
[ALLEEG, EEG, CURRENTSET] = eeg_store(ALLEEG, EEG, 0);

% Ask for components to remove
compToRemove = input('Enter the components to remove (e.g., [1 6 13]): ');

% Remove specified ICA components
EEG = pop_subcomp( EEG, compToRemove, 0);
EEG = eeg_checkset( EEG );
EEG = pop_reref( EEG, []);
EEG = pop_saveset( EEG, 'filename', ['LV', subject, '_TE_rejComp.set'], 'filepath', datasetPath);
eeglab redraw;
% Plot the spectrum and ask for user validation
figure; pop_spectopo(EEG, 1, [0 870448.0068], 'EEG', 'freq', [3 6 12 20], 'freqrange',[2 40], 'electrodes','off');
validSpectrum = input('Is the spectrum valid? Yes (1) or No (0): ');

% Check user response
if ~validSpectrum
    fprintf('Spectrum not valid. Exiting...\n');
    return;
end

% Load full dataset with all channels
EEG_full = pop_loadset('filename', ['LV', subject, '_TE_rejComp.set'], 'filepath', datasetPath);
eeglab redraw;
% Interpolate
channelsToInterpolate = input('Enter channels to interpolate (e.g., [1 2 5]): ');
EEG = pop_select(EEG, 'rmchannel', channelsToInterpolate);
EEG = pop_interp(EEG, EEG_full.chanlocs(channelsToInterpolate), 'spherical');

% Rereference
% Save the dataset with subject ID in the file name
EEG = pop_saveset( EEG, 'filename', ['LV',subject, '_TE_final.set'], 'filepath', datasetPath);
EEGfull =pop_loadset('filename', ['LV', subject, '_TE_merged.set'], 'filepath', datasetPath);

boundary_idx = find(strcmp({EEG.event.code}, 'New Segment'), 1, 'last');
split_point = EEG.event(boundary_idx).latency;

EEG1 = pop_select(EEG, 'point', [1 split_point]);
EEG2 = pop_select(EEG, 'point', [split_point+1 EEG.pnts]);
% Plot the final spectrum
fig1 = figure; pop_spectopo(EEG1, 1, [0 870448.0068], 'EEG', 'freq', [2 6 12 20], 'freqrange',[2 40], 'electrodes','off');
fig2 = figure; pop_spectopo(EEG2, 2, [0 870448.0068], 'EEG', 'freq', [2 6 12 20], 'freqrange',[2 40], 'electrodes','off');



% Ask for subject ID
% Save the dataset with subject ID in the file name
EEG1 = pop_saveset( EEG1, 'filename', ['LV', subject, '_TE1_final.set'], 'filepath', datasetPath);
EEG2 = pop_saveset( EEG2, 'filename', ['LV', subject, '_TE2_final.set'], 'filepath', datasetPath);

% Save the figure as an image
set(fig1, 'PaperPositionMode', 'auto');  % Set PaperPositionMode property
saveas(fig1, fullfile(datasetPath, ['LV' subject '_TE1_finalSpectrum.png']));
set(fig2, 'PaperPositionMode', 'auto');  % Set PaperPositionMode property
saveas(fig2, fullfile(datasetPath, ['LV' subject '_TE2_finalSpectrum.png']));

fprintf('Process completed and data saved.\n');
fprintf('Process completed and data saved.\n');

%%
EEG =pop_loadset('filename', ['LV', subject, '_TE_final.set'], 'filepath', datasetPath);

boundary_idx = find(strcmp({EEG.event.code}, 'New Segment'), 1, 'last');
split_point = EEG.event(boundary_idx).latency;

EEG1 = pop_select(EEG, 'point', [1 split_point]);
EEG2 = pop_select(EEG, 'point', [split_point+1 EEG.pnts]);
% Plot the final spectrum
fig1 = figure; pop_spectopo(EEG1, 1, [0 870448.0068], 'EEG', 'freq', [2 6 12 20], 'freqrange',[2 40], 'electrodes','off');
fig2 = figure; pop_spectopo(EEG2, 2, [0 870448.0068], 'EEG', 'freq', [2 6 12 20], 'freqrange',[2 40], 'electrodes','off');



% Ask for subject ID
% Save the dataset with subject ID in the file name
EEG1 = pop_saveset( EEG1, 'filename', ['LV', subject, '_TE1_final.set'], 'filepath', datasetPath);
EEG2 = pop_saveset( EEG2, 'filename', ['LV', subject, '_TE2_final.set'], 'filepath', datasetPath);

% Save the figure as an image
set(fig1, 'PaperPositionMode', 'auto');  % Set PaperPositionMode property
saveas(fig1, fullfile(datasetPath, ['LV' subject '_TE1_finalSpectrum.png']));
set(fig2, 'PaperPositionMode', 'auto');  % Set PaperPositionMode property
saveas(fig2, fullfile(datasetPath, ['LV' subject '_TE2_finalSpectrum.png']));

fprintf('Process completed and data saved.\n');
fprintf('Process completed and data saved.\n');