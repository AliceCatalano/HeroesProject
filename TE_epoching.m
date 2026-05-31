clear, clc, close all

addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0';
eeglab;
%subj x trial x chan x freq
subjects = {'LV04', 'LV05', 'LV06', 'LV07','LV08', 'LV09','LV10', 'LV11','LV12', 'LV14', 'LV15', 'LV16', 'LV17','LV18','LV20'};
%subjects = {'LV20'};
base_path = '/home/acatalano/Desktop/HeroesData';

for i = 1:length(subjects)
    subject = subjects{i};
    subjectFolder = fullfile(base_path, subject, 'Elastici');
    
    for j =1:2
        eegFileName=  sprintf('%s_TE%d_MvOn.set', subject,j);
        EEG = pop_loadset('filename', eegFileName, 'filepath', subjectFolder);
        EEG = pop_epoch( EEG, {'MvOn'}, [-0.4  1], 'newname', [subject '_TE' j '_final_epochs'], 'epochinfo', 'yes');
        [ALLEEG, EEG, CURRENTSET] = pop_newset(ALLEEG, EEG, 0, 'setname',eegFileName, 'gui', 'off');
        EEG = eeg_checkset(EEG);
        pop_eegplot( EEG, 1, 1, 1);
        eeglab redraw;
        eegFinalName=  sprintf('%s_TE%d_final_epochs.set', subject,j);
        EEG= pop_saveset( EEG, 'filename', eegFinalName, 'filepath', subjectFolder);
    end
end
% [ALLEEG, EEG, CURRENTSET] = eeg_store( ALLEEG, EEG, 0 );
% EEG = pop_epoch( EEG, {  'S1'  'S10'  'S11'  'S12'  'S13'  'S14'  'S16'  'S17'  'S18'  'S19'  'S2'  'S20'  'S21'  'S22'  'S23'  'S24'  'S25'  'S26'  'S27'  'S28'  'S29'  'S3'  'S30'  'S31'  'S32'  'S33'  'S34'  'S35'  'S36'  'S37'  'S38'  'S39'  'S4'  'S40'  'S41'  'S42'  'S43'  'S44'  'S45'  'S46'  'S47'  'S48'  'S49'  'S5'  'S50'  'S6'  'S7'  'S8'  'S9'}, [-1  5], 'newname', 'Palline16_Final epochs', 'epochinfo', 'yes');
% [ALLEEG EEG CURRENTSET] = pop_newset(ALLEEG, EEG, 1,'savenew','C:\\Users\\Alice Catalano\\Desktop\\Behavioural-and-EEG\\Control\\LC16\\Palline\\16Epoch.set','gui','off'); 
% pop_eegplot( EEG, 1, 1, 1);
% eeglab redraw;