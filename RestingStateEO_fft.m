clear, close all
restoredefaultpath;
addpath '/home/acatalano/Documents/fieldtrip-20241219';
ft_defaults;
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0';
eeglab;

subjects = {'LV01','LV04', 'LV05', 'LV06', 'LV07', 'LV08', 'LV09', 'LV10', 'LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV17','LV18', 'LV19','LV20'}; 
%subjects =  {'LV07'};
base_path = '/home/acatalano/Desktop/HeroesData';
images_path = '/home/acatalano/Desktop/HeroesData/RestingState/fftImages';  % fixed typo (added /home/acatalano)

conditions = {'EO1', 'EO2'};
bands = {'Theta', 'Alpha', 'Beta', 'Gamma'};
freq_ranges = [4 8; 8 14; 15 25; 25 35];

%% Frequency analysis on all frequency and normalization of power distributetd on channels
nSubj = length(subjects);
nBands = length(bands);
EEG_reference = pop_loadset('filename', 'LV04_EO_downS_filt.set', 'filepath', '/home/acatalano/Desktop/HeroesData/LV04/RestingState');

for i = 1:length(subjects)
    subject = subjects{i};
    eegFilePath = fullfile(base_path, subject, '/RestingState');

    % Create a figure for all topoplots (2x4)
    fig = figure('Name', ['Power Topographies - ' subject], 'Position', [100 100 1200 600]);
    % Figure 1: all topoplots (bands x conditions) 2x4
    fig1 = figure('Name', ['Power Topographies (bands x conditions) - ' subject], 'Position', [100 100 1200 600]);

    % Figure 2: normalized topographies (1x2, conditions)
    fig2 = figure('Name', ['Normalized Topographies - ' subject], 'Position', [200 200 1200 400]);
    for cond = 1:length(conditions)
        condition = conditions{cond};
        eeg_filename = [subject '_' condition '_final.set'];
        converted_file = [subject '_' condition '_Fieldtrip.mat'];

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
        cfg.method = 'mtmfft';
        cfg.taper = 'hanning';
        cfg.pad = 'nextpow2';
        cfg.foi = 2:0.5:40;
        cfg.keeptrials = 'no';
        cfg.channel = 'EEG';

        TFRhann = ft_freqanalysis(cfg, data);

         % ===== Reorder FieldTrip channels to match EEGLAB order =====
        eeg_labels = {EEG_reference.chanlocs.labels}';   % EEGLAB reference order
        ft_labels  = TFRhann.label;           % Current FieldTrip order

        % Find matching indices
        [~, reorder_idx] = ismember(eeg_labels, ft_labels);
        
        % Safety check
        if any(reorder_idx == 0)
            error('Channel mismatch between EEGLAB and FieldTrip labels.');
        end
        
        % Reorder power spectrum (chan × freq)
        TFRhann.powspctrm = TFRhann.powspctrm(reorder_idx, :);
        
        % Reorder labels
        TFRhann.label = eeg_labels(:);
        % Extract XYZ coordinates from EEGLAB
        X = [EEG_reference.chanlocs.X]';
        Y = [EEG_reference.chanlocs.Y]';
        Z = [EEG_reference.chanlocs.Z]';
        TFRhann.elec.label   = {EEG_reference.chanlocs.labels}';
        TFRhann.elec.chanpos = [X Y Z];
        TFRhann.elec.elecpos = [X Y Z];
  
        for b = 1:length(bands)
            fmin = freq_ranges(b,1);
            fmax = freq_ranges(b,2);

            fs = find(TFRhann.freq <= fmin, 1, 'last');
            fe = find(TFRhann.freq <= fmax, 1, 'last');

            bandfrac = (TFRhann.powspctrm(:, fs:fe) - nanmean(nanmean(TFRhann.powspctrm(:, fs:fe),2),1)) ./ nanmean(nanmean(TFRhann.powspctrm(:, fs:fe),2),1);
            channels_band = squeeze(nanmean(bandfrac, 2));
            % Ensure row vector

            figure(fig1);
            subplot(2,4,(cond-1)*length(bands) + b);
            topoplot(channels_band, EEG.chanlocs, 'electrodes', 'on', 'gridscale', 100, 'headrad', 0.65);
            colorbar;
            title([bands{b} ' - ' condition]);
        end
        % 
        % Compute average power across channels for each frequency bin
        mean_scalp = nanmean(TFRhann.powspctrm(:, :), 1);  % 1 x nFreqBins
        bandpow_norm = TFRhann.powspctrm(:, :) - repmat(mean_scalp, size(TFRhann.powspctrm(:, :),1), 1); % repmat crea una matrice 63x77 in cui copia su ogni canale tutti i valori delle frequenze medie
        TFRhann_norm = TFRhann;
        TFRhann_norm.powspctrm = bandpow_norm;
        plot(nanmean(TFRhann_norm.powspctrm))
        % ===== Store =====
        if cond == 1
            all_data_cond1_norm{i} = TFRhann_norm;
            RestingStateEO1_allSbjMatrix(i,:,:) = TFRhann_norm.powspctrm;
        else
            all_data_cond2_norm{i} = TFRhann_norm;
            RestingStateEO2_allSbjMatrix(i, :,:) = TFRhann_norm.powspctrm;
        end
        % Optionally, divide by the mean if you want relative (% change)
        % bandpow_norm = bandpow_norm ./ repmat(mean_scalp, size(bandpow,1), 1);
        
        % Average across frequencies in this band
        channels_band = squeeze(nanmean(bandpow_norm, 2));
        figure(fig2);
        subplot(1, length(conditions), cond);
        topoplot(channels_band, EEG.chanlocs, 'electrodes', 'on', 'gridscale', 100, 'headrad', 0.65);
        colorbar;
        title(['Topographies - ' subject ' - ' condition]);

    end

    sgtitle(['Topographies - ' subject]);
    save_filename = fullfile(images_path, [subject '_TopographiesChannelNorm.png']);
    saveas(fig, save_filename);
    close(fig); 
end

