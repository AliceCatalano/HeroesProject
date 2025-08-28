% EEGLAB history file generated on the 26-Aug-2025
% ------------------------------------------------
[ALLEEG EEG CURRENTSET ALLCOM] = eeglab;
EEG = pop_loadset('filename','LV07_final.set','filepath','C:\\Alice\\HEROES\\VirtualData\\Subjects\\LV07\\');
[ALLEEG, EEG, CURRENTSET] = eeg_store( ALLEEG, EEG, 0 );
EEG = pop_epoch( EEG, {  'T  1'  }, [-1  5], 'newname', ' resampled epochs', 'epochinfo', 'yes');
[ALLEEG EEG CURRENTSET] = pop_newset(ALLEEG, EEG, 1,'gui','off'); 
eeglab redraw;
