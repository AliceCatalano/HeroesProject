clear, clc, close all
addpath 'C:\Users\Alice Catalano\Desktop\Behavioural-and-EEG\eeglab2024.0'
eeglab;
% Base folder path for data analysis
baseFolderPath = 'C:\Alice\HEROES\VirtualData\Subjects';

% List of subjects or sessions to process
%subjects = {'LV01', 'LV05', 'LV07', 'LV08', 'LV09', 'LV10', 'LV11', 'LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV18', 'LV19', 'LV20'};
subjects = {'LV04'};



% Loop through each subject/session
for i = 1:length(subjects)
    subject = subjects{i};

    eegFilePath = fullfile(baseFolderPath, subject);
    %eegFileName1 = [subject '.vhdr'];
    eegFileName1 = [subject '.set'];
    
    % Load EEG data
    
    %EEG = pop_loadbv(eegFilePath, eegFileName1);
    EEG = pop_loadset('filename', eegFileName1, 'filepath', eegFilePath);
    EEG = pop_resample( EEG, 250) ;
    EEG = pop_eegfiltnew(EEG, 45, 50, [], 1, [], 0);
    EEG = pop_eegfiltnew(EEG, 2, 40, [], 0, [], 0);
    
    %EEG = pop_select( EEG, 'rmchannel',{'CP1'});
    %EEG = pop_newset(ALLEEG, EEG, 1,'gui','off');
    EEG = pop_saveset(EEG, 'filename', [subject '_downS_filt.set'], 'filepath', eegFilePath);
    eeglab redraw
end
 