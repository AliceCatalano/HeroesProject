% EEGLAB history file generated on the 18-Aug-2025
% ------------------------------------------------
[ALLEEG EEG CURRENTSET ALLCOM] = eeglab;
EEG = pop_loadset('filename','LV04_downS_filt.set','filepath','C:\\Alice\\HEROES\\VirtualData\\Subjects\\LV04\\');
[ALLEEG, EEG, CURRENTSET] = eeg_store( ALLEEG, EEG, 0 );
pop_eegplot( EEG, 1, 1, 1);
EEG = eeg_eegrej( EEG, rm_intervals_sec);
[ALLEEG EEG CURRENTSET] = pop_newset(ALLEEG, EEG, 1,'gui','off'); 
eeglab('redraw');
eeglab redraw;
