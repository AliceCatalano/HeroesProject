clear, clc, close all
addpath 'C:\Users\Alice Catalano\Desktop\Behavioural-and-EEG\eeglab2024.0'

% Base folder path for data analysis
baseFolderPath = 'C:\Alice\HEROES\VirtualData\Subjects';

% List of subjects or sessions to process
subjects = {'LV07'};

eeglab;

% Loop through each subject/session
for i = 1:length(subjects)
    subject = subjects{i};

    eegFilePath = ['C:\Alice\HEROES\VirtualData\Subjects\', subject, '\Elastici'];
    eegFileName1 = [subject '_TE1.vhdr'];
    eegFileName2 = [subject '_TE2.vhdr'];

    % Load EEG data
    EEG1 = pop_loadbv(eegFilePath, eegFileName1);
    EEG2 = pop_loadbv(eegFilePath, eegFileName2);
    
    response_label = 'Response';  % <-- change this if needed
    response_events1 = strcmp({EEG1.event.code}, response_label);
    if any(response_events1)
        last_response_latency1 = EEG1.event(find(response_events1, 1, 'last')).latency;
        EEG1 = pop_select(EEG1, 'point', [1 floor(last_response_latency1)]);
        EEG1 = eeg_checkset(EEG1);
    else
        warning('No "Response" events found in EEG1.');
    end
    
    % Crop EEG2 after last 'Response'
    response_events2 = strcmp({EEG2.event.code}, response_label);
    if any(response_events2)
        last_response_latency2 = EEG2.event(find(response_events2, 1, 'last')).latency;
        EEG2 = pop_select(EEG2, 'point', [1 floor(last_response_latency2)]);
        EEG2 = eeg_checkset(EEG2);
    else
        warning('No "Response" events found in EEG2.');
    end

    OUTEEG = pop_mergeset ( EEG1, EEG2, 'keepall');
    mEEG = pop_resample( OUTEEG, 250) ;
    mEEG = pop_eegfiltnew(mEEG, 45, 50, [], 1, [], 0);
    mEEG = pop_eegfiltnew(mEEG, 2, 40, [], 0, [], 0);
    
    %EEG = pop_select( EEG, 'rmchannel',{'CP1'});
    mEEG = pop_newset(ALLEEG, mEEG, 1,'gui','off');
    mEEG = pop_saveset(mEEG, 'filename', [subject '_TE_merged.set'], 'filepath', eegFilePath);
    eeglab redraw
end
 