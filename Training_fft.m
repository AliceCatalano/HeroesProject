clear, close all
restoredefaultpath;
addpath '/home/acatalano/Documents/MATLAB/fieldtrip-20250106';
ft_defaults;
addpath '/home/acatalano/Matlab/eeglab_current/eeglab2026.0.0';
eeglab;

subjects = {'LV01','LV05','LV07','LV08','LV10','LV11','LV12','LV13','LV14','LV15','LV16','LV17','LV18','LV19','LV20'};

base_path = '/home/acatalano/Desktop/HeroesData';
images_path = '/home/acatalano/Desktop/HeroesData/Training';

bands = {'Theta', 'Alpha', 'Beta', 'Gamma'};
freq_ranges = [4 8; 8 14; 15 25; 25 35];

%% Frequency analysis on all frequency and normalization of power distributetd on channels
nSubj = length(subjects);
nBands = length(bands);
EEG_reference = pop_loadset('filename', 'LV04_EO_downS_filt.set', 'filepath', '/home/acatalano/Desktop/HeroesData/LV04/RestingState');

for i = 1:length(subjects)
    subject = subjects{i};
    eegFilePath = fullfile(base_path, subject);

    % Create a figure for all topoplots (2x4)
    fig = figure('Name', ['Power Topographies - ' subject], 'Position', [100 100 1200 600]);
    % Figure 1: all topoplots (bands x conditions) 2x4
    fig1 = figure('Name', ['Power Topographies (bands x conditions) - ' subject], 'Position', [100 100 1200 600]);

    % Figure 2: normalized topographies (1x2, conditions)
    fig2 = figure('Name', ['Normalized Topographies - ' subject], 'Position', [200 200 1200 400]);

    eeg_filename = [subject '_onSet_epochs.set'];
    converted_file = [subject '_training_Fieldtrip.mat'];

    EEG = pop_loadset('filename', eeg_filename, 'filepath', eegFilePath);
    load(fullfile(eegFilePath, converted_file));

    for ch = 1:numel(data.label)
        vals = cellfun(@(x) x(ch,:), data.trial, 'UniformOutput', false);
        if all(cellfun(@(x) all(isnan(x)), vals))
            fprintf('Channel %s is all NaN\n', data.label{ch});
        end
    end

    % Frequency analysis configuration
    
    cfg = [];
    cfg.output = 'pow';
    cfg.taper = 'hann';
    cfg.pad = 'nextpow2';
    cfg.foi = 2:0.5:40;
    cfg.method     = 'mtmconvol';
    cfg.t_ftimwin  = 0.2 * ones(size(cfg.foi));
    cfg.toi        = -1:0.05:5;
    cfg.keeptrials = 'yes';
    cfg.channel = 'EEG';

    TFRhann = ft_freqanalysis(cfg, data);

    % ===== Reorder FieldTrip channels to match EEGLAB order =====
    eeg_labels = {EEG_reference.chanlocs.labels}';   % EEGLAB reference order
    ft_labels  = TFRhann.label;           % Current FieldTrip order

    % Find matching indices
    [~, reorder_idx] = ismember(eeg_labels, ft_labels);

    % Safety check
    if any(reorder_idx == 0)
        warning('Channel mismatch between EEGLAB and FieldTrip labels.');
    end

    % Reorder power spectrum (chan × freq)
    TFRhann.powspctrm = TFRhann.powspctrm(:,reorder_idx,:,:);

    % Reorder labels
    TFRhann.label = eeg_labels(:);
    % Extract XYZ coordinates from EEGLAB
    X = [EEG_reference.chanlocs.X]';
    Y = [EEG_reference.chanlocs.Y]';
    Z = [EEG_reference.chanlocs.Z]';
    TFRhann.elec.label   = {EEG_reference.chanlocs.labels}';
    TFRhann.elec.chanpos = [X Y Z];
    TFRhann.elec.elecpos = [X Y Z];
    
    TFRhann = taperSkippedTrials(TFRhann, subject);
    size(TFRhann.powspctrm,1)

    for b = 1:length(bands)
        fmin = freq_ranges(b,1);
        fmax = freq_ranges(b,2);

        fs = find(TFRhann.freq <= fmin, 1, 'last');
        fe = find(TFRhann.freq <= fmax, 1, 'last');

        bandfrac = (TFRhann.powspctrm(:, :, fs:fe,:) - nanmean(TFRhann.powspctrm(:, :, fs:fe,:),[3 2 4 1]) )./ nanmean(TFRhann.powspctrm(:, :, fs:fe,:),[3 2 4 1]);
        channels_band = squeeze(nanmean(bandfrac, [1 3 4]));
        % Ensure row vector

        figure(fig1);
        subplot(1, nBands, b);
        topoplot(channels_band, EEG.chanlocs, 'electrodes', 'on', 'gridscale', 100, 'headrad', 0.65);
        colorbar;
        title([bands{b}]);
    end
    %
    % Compute average power across channels for each frequency bin
    mean_scalp = nanmean(TFRhann.powspctrm(:,:,:,:),2);  % 1x1 x nFreqBins
    bandpow_norm = TFRhann.powspctrm(:,:,:,:) - mean_scalp; % repmat crea una matrice 63x4x77 in cui copia su ogni canale tutti i valori delle frequenze medie
    TFRhann_norm = TFRhann;
    TFRhann_norm.powspctrm = bandpow_norm;

    Training_allSbjMatrix(i,:,:,:,:) = TFRhann_norm.powspctrm;
    
    pow_norm = (TFRhann.powspctrm(:,:,:,:) - nanmean(TFRhann.powspctrm(:,:, :, :), [1 2 3 4])) ./ nanmean(TFRhann.powspctrm(:,:, :, :), [1 2 3 4]);
    Training_ERD_Matrix(i,:,:,:,:) = pow_norm;
    
    % Optionally, divide by the mean if you want relative (% change)
    % bandpow_norm = bandpow_norm ./ repmat(mean_scalp, size(bandpow,1), 1);

    % Average across frequencies in this band
    channels_band = squeeze(nanmean(bandpow_norm, [1 3 4]));
    figure(fig2);
   
    topoplot(channels_band, EEG.chanlocs, 'electrodes', 'on', 'gridscale', 100, 'headrad', 0.65);
    colorbar;
    title(['Topographies - ' subject]);

    sgtitle(['Topographies - ' subject]);
    % save_filename = fullfile(images_path, [subject '_TopographiesChannelNorm.png']);
    % saveas(fig, save_filename);
    % close(fig);
end
save(fullfile(images_path, 'Training_allSbjMatrix.mat'), 'Training_allSbjMatrix', 'subjects', '-v7.3');

