clear, clc, close all
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab;
% Base folder path for data analysis
baseFolderPath = '/home/acatalano/Desktop/HeroesData';

% List of subjects or sessions to process
%subjects = {'LV01', 'LV05', 'LV07', 'LV08', 'LV09', 'LV10', 'LV11', 'LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV18', 'LV19', 'LV20'};
subjects = {'LV17'};



% Loop through each subject/session
for i = 1:length(subjects)
    subject = subjects{i};
    eegFilePath = fullfile(baseFolderPath, subject, '/RestingState');
    eegFileName1 = [subject '_EO1.vhdr'];
    eegFileName2 = [subject '_EO2.vhdr'];
    

    % Load EEG data
    EEG1 = pop_loadbv(eegFilePath, eegFileName1);
    EEG2 = pop_loadbv(eegFilePath, eegFileName2);
    
    OUTEEG = pop_mergeset ( EEG1, EEG2, 'keepall');
    mEEG = pop_resample( OUTEEG, 250) ;
    mEEG = pop_eegfiltnew(mEEG, 45, 50, [], 1, [], 0);
    mEEG = pop_eegfiltnew(mEEG, 2, 40, [], 0, [], 0);
    
    %EEG = pop_select( EEG, 'rmchannel',{'CP1'});
    mEEG = pop_newset(ALLEEG, mEEG, 1,'gui','off');
    
    EEG = pop_saveset(mEEG, 'filename', [subject '_EO_downS_filt.set'], 'filepath', eegFilePath);
    eeglab redraw
end
 