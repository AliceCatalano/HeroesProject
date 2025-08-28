%code to run after ICA
addpath 'C:\Users\Alice Catalano\Desktop\Behavioural-and-EEG\eeglab2024.0'
[ALLEEG, EEG, CURRENTSET, ALLCOM] = eeglab;

% Load initial dataset
subject = input('Enter the subject name (e.g., LV#): ', 's');
datasetFilename = input('Enter the dataset filename (e.g., LV#_ICA.set): ', 's');
datasetPath = ['C:\Alice\HEROES\VirtualData\Subjects\LV', subject];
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
EEG = pop_saveset( EEG, 'filename', ['LV', subject, '_rejComp.set'], 'filepath', datasetPath);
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
%fullDatasetPath = input('Enter the  dataset path : ', 's');
EEG_full = pop_loadset('filename', ['LV', subject, '_rejComp.set'], 'filepath', datasetPath);
eeglab redraw;
% Interpolate
channelsToInterpolate = input('Enter channels to interpolate (e.g., [1 2 5]): ');

% Interpolate channel  USE ONLY IF A CHANNEL HAS TO BE REMOVED AFTER
% SPECTUM INSPECTION
%EEG = pop_select(EEG, 'rmchannel', [channelsToInterpolate]);
EEG = pop_interp(EEG, EEG_full.chanlocs(channelsToInterpolate), 'spherical');
eeglab redraw
% Rereference
% Save the dataset with subject ID in the file name
figure; pop_spectopo(EEG, 1, [0 870448.0068], 'EEG', 'freq', [3 6 12 20], 'freqrange',[2 40], 'electrodes','off');
EEG = pop_saveset( EEG, 'filename', ['LV', subject, '_final.set'], 'filepath', datasetPath);


fprintf('Process completed and data saved.\n');
fprintf('Process completed and data saved.\n');