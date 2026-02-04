clear, close all

addpath 'C:\Users\Alice Catalano\Desktop\Behavioural-and-EEG\eeglab2024.0'
eeglab;

subject = '18';
EEG1 = pop_loadbv('C:\Alice\HEROES\VirtualData\Subjects\LV18\', 'LV18_TE1.vhdr');

clear, close all

addpath 'C:\Users\Alice Catalano\Desktop\Behavioural-and-EEG\eeglab2024.0'
eeglab;

subject = '18';
EEG1 = pop_loadbv('C:\Alice\HEROES\VirtualData\Subjects\LV18\', 'LV18_TE1.vhdr');

% Crop EEG1 after last 'Response'
response_label = 'Response';  % <-- change this if needed
response_events1 = strcmp({EEG1.event.code}, response_label)
if any(response_events1)
    last_response_latency1 = EEG1.event(find(response_events1, 1, 'last')).latency
    EEG1 = pop_select(EEG1, 'point', [1 floor(last_response_latency1)]);
    EEG1 = eeg_checkset(EEG1);
else
    warning('No "Response" events found in EEG1.');
end

% Load EEG2
EEG2 = pop_loadbv('C:\Alice\HEROES\VirtualData\Subjects\LV18\', 'LV18_TE2.vhdr');

% Crop EEG2 after last 'Response'
response_events2 = strcmp({EEG2.event.code}, response_label);
if any(response_events2)
    last_response_latency2 = EEG2.event(find(response_events2, 1, 'last')).latency;
    EEG2 = pop_select(EEG2, 'point', [1 floor(last_response_latency2)]);
    EEG2 = eeg_checkset(EEG2);
else
    warning('No "Response" events found in EEG2.');
end

% Merge trimmed datasets
OUTEEG = pop_mergeset(EEG1, EEG2, 'keepall');

% Continue your processing
tryEEG = pop_resample(OUTEEG, 250);
tryEEG = pop_eegfiltnew(tryEEG, 45, 50, [], 1, [], 0);
tryEEG = pop_eegfiltnew(tryEEG, 2, 40, [], 1, 0, 1, 0);
tryEEG = pop_saveset(tryEEG, 'filename', 'LV18_TE_merged.set', 'filepath', 'C:\Alice\HEROES\VirtualData\Subjects\LV18');



% Merge trimmed datasets
OUTEEG = pop_mergeset(EEG1, EEG2, 'keepall');

% Continue your processing
tryEEG = pop_resample(OUTEEG, 250);
tryEEG = pop_eegfiltnew(tryEEG, 45, 50, [], 1, [], 0);
tryEEG = pop_eegfiltnew(tryEEG, 2, 40, [], 1, 0, 1, 0);
tryEEG = pop_saveset(tryEEG, 'filename', 'LV18_TE_merged.set', 'filepath', 'C:\Alice\HEROES\VirtualData\Subjects\LV18');

