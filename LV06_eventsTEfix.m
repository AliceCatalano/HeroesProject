clear; clc; close all;

addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab;

baseFolderPath = '/home/acatalano/Desktop/HeroesData';
other_subjects = {'LV04','LV05','LV07','LV08','LV09','LV10','LV11', ...
                  'LV12','LV13','LV14','LV15','LV16','LV17','LV18','LV20'};
lv06_subject   = 'LV06';

EXPECTED_OFFSET_S = 10.0;
DEVIATION_WARN_S  = 1.0;

%% PHASE 1: Measure Ex->Ts offset across all other subjects
ex_to_ts_offsets_TE1 = [];
ex_to_ts_offsets_TE2 = [];

for s = 1:numel(other_subjects)
    subject      = other_subjects{s};
    elasticiPath = fullfile(baseFolderPath, subject, 'Elastici');

    for teNum = 1:2
        datasetFilename = sprintf('%s_TE%d_final.set', subject, teNum);
        if ~isfile(fullfile(elasticiPath, datasetFilename))
            fprintf('[SKIP] %s TE%d\n', subject, teNum); continue;
        end

        EEG    = pop_loadset('filename', datasetFilename, 'filepath', elasticiPath);
        events = EEG.event;
        fs     = EEG.srate;
        found_pairs = 0;

        for evIdx = 1:length(events)
            if isfield(events(evIdx), 'code') && strcmp(events(evIdx).code, 'Ex')
                for nextIdx = evIdx+1 : length(events)
                    if ~isfield(events(nextIdx), 'code'), continue; end
                    if strcmp(events(nextIdx).code, 'Ex'), break; end % next trial
                    if contains(events(nextIdx).code, 'Ts')
                        offset = (events(nextIdx).latency - events(evIdx).latency) / fs;
                        if teNum == 1
                            ex_to_ts_offsets_TE1(end+1) = offset; %#ok<SAGROW>
                        else
                            ex_to_ts_offsets_TE2(end+1) = offset; %#ok<SAGROW>
                        end
                        found_pairs = found_pairs + 1;
                        break;
                    end
                end
            end
        end
        fprintf('%s TE%d — %d Ex->Ts pairs\n', subject, teNum, found_pairs);
    end
end

% Summarise and warn if offset deviates from expected 10s
for teNum = 1:2
    if teNum == 1, offsets = ex_to_ts_offsets_TE1; else, offsets = ex_to_ts_offsets_TE2; end
    if ~isempty(offsets)
        m = mean(offsets); s = std(offsets);
        fprintf('\nTE%d Ex->Ts: mean=%.4fs  std=%.4fs  (n=%d)\n', teNum, m, s, numel(offsets));
        if abs(m - EXPECTED_OFFSET_S) > DEVIATION_WARN_S
            warning('TE%d offset (%.3fs) deviates %.3fs from expected %.1fs!', ...
                teNum, m, abs(m - EXPECTED_OFFSET_S), EXPECTED_OFFSET_S);
        else
            fprintf('  ✓ Within %.1fs of expected %.1fs\n', DEVIATION_WARN_S, EXPECTED_OFFSET_S);
        end
        if teNum == 1, mean_offset_TE1 = m; else, mean_offset_TE2 = m; end
    else
        warning('No Ex->Ts pairs found for TE%d. Using 0.', teNum);
        if teNum == 1, mean_offset_TE1 = 0; else, mean_offset_TE2 = 0; end
    end
end

%% PHASE 2: Insert synthetic Ts into LV06 and save
lv06_elasticiPath = fullfile(baseFolderPath, lv06_subject, 'Elastici');
durations_lv06    = NaN(5, 2);
mean_offsets      = [mean_offset_TE1, mean_offset_TE2];

for teNum = 1:2
    datasetFilename = sprintf('%s_TE%d_final.set', lv06_subject, teNum);
    if ~isfile(fullfile(lv06_elasticiPath, datasetFilename))
        fprintf('[SKIP] LV06 TE%d\n', teNum); continue;
    end

    EEG    = pop_loadset('filename', datasetFilename, 'filepath', lv06_elasticiPath);
    events = EEG.event;
    fs     = EEG.srate;
    mean_offset_samp = round(mean_offsets(teNum) * fs);

    fprintf('\nLV06 TE%d — offset=%.4fs (%d samples)\n', teNum, mean_offsets(teNum), mean_offset_samp);

    % Print current events for verification
    for k = 1:length(events)
        type_str = ''; code_str = '';
        if isfield(events(k), 'type'), type_str = num2str(events(k).type); end
        if isfield(events(k), 'code'), code_str = events(k).code; end
        fprintf('  [%3d] lat=%-8.0f type=%-10s code=%s\n', k, events(k).latency, type_str, code_str);
    end

    % Build blank template with same fields as existing events to avoid horzcat mismatch
    all_fields   = fieldnames(events);
    blank_ev     = cell2struct(repmat({[]}, numel(all_fields), 1), all_fields);
    synthetic_ts = blank_ev([]);  % empty struct array with correct fields
    inserted     = 0;

    for evIdx = 1:length(events)
        if isfield(events(evIdx), 'code') && strcmp(events(evIdx).code, 'Ex')
            new_lat = max(1, min(events(evIdx).latency + mean_offset_samp, EEG.pnts));

            % Skip if a real Ts already exists within ±50 samples
            already_exists = any(arrayfun(@(e) isfield(e,'code') && ...
                contains(e.code,'Ts') && abs(e.latency - new_lat) < 50, events));

            if ~already_exists
                ev          = blank_ev;
                ev.latency  = new_lat;
                ev.type     = 'Ts_synthetic';
                ev.code     = 'Ts';
                synthetic_ts(end+1) = ev; %#ok<SAGROW>
                inserted = inserted + 1;
                fprintf('  → Synthetic Ts at %d (Ex at %d)\n', new_lat, events(evIdx).latency);
            else
                fprintf('  → Ex at %d already has nearby Ts, skipping\n', events(evIdx).latency);
            end
        end
    end
    fprintf('  %d synthetic Ts inserted\n', inserted);

    % Merge, sort, and save
    new_events = [events, synthetic_ts];
    [~, idx]   = sort([new_events.latency]);
    EEG.event  = new_events(idx);
    EEG        = eeg_checkset(EEG, 'eventconsistency');

    out_filename = sprintf('%s_TE%d_final_syntheticTs.set', lv06_subject, teNum);
    pop_saveset(EEG, 'filename', out_filename, 'filepath', lv06_elasticiPath);
    fprintf('  Saved: %s\n', out_filename);

    % Compute durations: Ts -> Te / Response / L
    events_mod    = EEG.event;
    durations_sec = [];
    for evIdx = 1:length(events_mod)
        if isfield(events_mod(evIdx), 'code') && contains(events_mod(evIdx).code, 'Ts')
            for nextIdx = evIdx+1 : length(events_mod)
                if isfield(events_mod(nextIdx), 'code') && ...
                   (contains(events_mod(nextIdx).code, 'Te') || ...
                    contains(events_mod(nextIdx).code, 'Response') || ...
                    contains(events_mod(nextIdx).code, 'L'))
                    durations_sec(end+1,1) = (events_mod(nextIdx).latency - events_mod(evIdx).latency) / fs; %#ok<AGROW>
                    break;
                end
            end
        end
    end

    fprintf('  Durations (s): '); fprintf('%.2f  ', durations_sec); fprintf('\n');
    n = min(length(durations_sec), 5);
    durations_lv06(1:n, teNum) = durations_sec(1:n);
end

%% SUMMARY
fprintf('\nLV06 trial durations:\n');
fprintf('         TE1     TE2\n');
for t = 1:5
    fprintf('  Trial %d: %.2f    %.2f\n', t, durations_lv06(t,1), durations_lv06(t,2));
end
fprintf('  Mean:    %.2f    %.2f\n', mean(durations_lv06(:,1),'omitnan'), mean(durations_lv06(:,2),'omitnan'));

lv06_TE1_durations = durations_lv06(:,1);
lv06_TE2_durations = durations_lv06(:,2);
save(fullfile(baseFolderPath, 'LV06_synthetic_durations.mat'), ...
    'lv06_TE1_durations', 'lv06_TE2_durations', ...
    'mean_offset_TE1', 'mean_offset_TE2', ...
    'ex_to_ts_offsets_TE1', 'ex_to_ts_offsets_TE2');
fprintf('Saved: LV06_synthetic_durations.mat\n');