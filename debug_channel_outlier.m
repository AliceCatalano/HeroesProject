clear, close all
restoredefaultpath;
addpath '/home/acatalano/Documents/MATLAB/fieldtrip-20250106';
ft_defaults;
addpath '/home/acatalano/Matlab/eeglab_current/eeglab2026.0.0';
eeglab;

subjects = {'LV01','LV05','LV07','LV08','LV10','LV11','LV12','LV13','LV14','LV15','LV16','LV17','LV18','LV19','LV20'};

base_path = '/home/acatalano/Desktop/HeroesData';
images_path = '/home/acatalano/Desktop/HeroesProject/Training';

bands = {'Theta', 'Alpha', 'Beta', 'Gamma'};
freq_ranges = [4 8; 8 14; 15 25; 25 35];

% Frequency analysis on all frequency and normalization of power distributetd on channels
nSubj = length(subjects);
nBands = length(bands);
EEG_reference = pop_loadset('filename', 'LV04_EO_downS_filt.set', 'filepath', '/home/acatalano/Desktop/HeroesData/LV04/RestingState');
load(fullfile(images_path, 'Tfr_allSbj.mat'));
% Training_allSbjMatrix: subj(15) × trials(50) × chan(63) × freq(77) × time(121)

freq_vec = 2:0.5:40;
freq_ranges_debug = [15 25; 25 35];
band_names_debug = {'Beta', 'Gamma'};
chanlocs = EEG_reference.chanlocs;
chan_labels = {chanlocs.labels};

for b = 1:2
    fs = find(freq_vec >= freq_ranges_debug(b,1), 1, 'first');
    fe = find(freq_vec <= freq_ranges_debug(b,2), 1, 'last');

    % mean over trials, freq, time → subj × chan
    band_data = squeeze(nanmean(Training_allSbjMatrix(:, :, :, fs:fe, :), [2 4 5]));
    % band_data: subj(15) × chan(63)

    fprintf('\n=== %s band ===\n', band_names_debug{b});

    % find global max and min
    [max_val, max_lin] = max(band_data(:));
    [min_val, min_lin] = min(band_data(:));
    [max_subj, max_chan] = ind2sub(size(band_data), max_lin);
    [min_subj, min_chan] = ind2sub(size(band_data), min_lin);

    fprintf('Max value: %.4f → Subject: %s | Channel: %s\n', max_val, subjects{max_subj}, chan_labels{max_chan});
    fprintf('Min value: %.4f → Subject: %s | Channel: %s\n', min_val, subjects{min_subj}, chan_labels{min_chan});

    % show top 5 extreme channels per subject
    fprintf('\nMean per channel across subjects (sorted by abs value):\n');
    mean_per_chan = nanmean(band_data, 1);
    [~, sorted_idx] = sort(abs(mean_per_chan), 'descend');
    for k = 1:10
        fprintf('  Rank %2d — Channel: %-6s | Mean: %.4f\n', k, chan_labels{sorted_idx(k)}, mean_per_chan(sorted_idx(k)));
    end

    % show per subject the channel with highest abs value
    fprintf('\nPer subject: channel with highest absolute mean value:\n');
    for s = 1:length(subjects)
        subj_vals = band_data(s,:);
        [~, worst_chan] = max(abs(subj_vals));
        fprintf('  %s → Channel: %-6s | Value: %.4f\n', subjects{s}, chan_labels{worst_chan}, subj_vals(worst_chan));
    end

    % heatmap subj × chan to visualise the full picture
    fig_debug = figure('Name', ['Debug ' band_names_debug{b} ' — subj x chan']);
    imagesc(band_data);
    colorbar;
    colormap(jet);
    xlabel('Channel index');
    ylabel('Subject');
    yticks(1:length(subjects));
    yticklabels(subjects);
    xticks(1:length(chan_labels));
    xticklabels(chan_labels);
    xtickangle(90);
    title([band_names_debug{b} ' — mean power per subject and channel']);
    set(gcf, 'Position', [200 200 1800 500]);

    % highlight T8 specifically
    t8_idx = find(strcmpi(chan_labels, 'T8'));
    if ~isempty(t8_idx)
        fprintf('\nT8 (index %d) values per subject:\n', t8_idx);
        for s = 1:length(subjects)
            fprintf('  %s → T8: %.4f\n', subjects{s}, band_data(s, t8_idx));
        end
        fprintf('T8 mean across subjects: %.4f\n', nanmean(band_data(:, t8_idx)));
        fprintf('T8 std  across subjects: %.4f\n', nanstd(band_data(:, t8_idx)));
    else
        fprintf('Channel T8 not found in chanlocs labels.\n');
    end
end