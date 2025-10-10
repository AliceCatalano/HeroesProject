clear, close all
restoredefaultpath;
addpath '/home/acatalano/Documents/fieldtrip-20241219';
ft_defaults;
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0';
eeglab;

subjects = {'LV17'};%{'LV01','LV04', 'LV05', 'LV06', 'LV07', 'LV08', 'LV09', 'LV10', 'LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV17','LV18', 'LV19','LV20'};

base_path = '/home/acatalano/Desktop/HeroesData';
images_path = '/home/acatalano/Desktop/HeroesData/RestingStateFFT';  % fixed typo (added /home/acatalano)

conditions = {'EO1', 'EO2'};
bands = {'Theta', 'Alpha', 'Beta', 'Gamma'};
freq_ranges = [4 8; 8 14; 15 25; 25 35];

for i = 1:length(subjects)
    subject = subjects{i};
    eegFilePath = fullfile(base_path, subject, '/RestingState');

    % Create a figure for all topoplots (2x4)
    fig = figure('Name', ['Power Topographies - ' subject], 'Position', [100 100 1200 600]);

    for cond = 1:length(conditions)
        condition = conditions{cond};
        eeg_filename = [subject '_' condition '_final.set'];
        converted_file = [subject '_' condition '_Fieldtrip.mat'];

        EEG = pop_loadset('filename', eeg_filename, 'filepath', eegFilePath);
        load(fullfile(eegFilePath, converted_file));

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

        for b = 1:length(bands)
            fmin = freq_ranges(b,1);
            fmax = freq_ranges(b,2);

            fs = find(TFRhann.freq <= fmin, 1, 'last');
            fe = find(TFRhann.freq <= fmax, 1, 'last');

            bandfrac = (TFRhann.powspctrm(:, fs:fe) - nanmean(nanmean(TFRhann.powspctrm(:, fs:fe),2),1)) ./ nanmean(nanmean(TFRhann.powspctrm(:, fs:fe),2),1);
            channels_band = squeeze(nanmean(bandfrac, 2));

            subplot(2,4,(cond-1)*4 + b);
            topoplot(channels_band, EEG.chanlocs, 'electrodes', 'on', 'gridscale', 100, 'headrad', 0.65);
            colorbar;
            title([bands{b} ' - ' condition]);
        end
    end

    sgtitle(['Topographies - ' subject]);
    save_filename = fullfile(images_path, [subject '_Topographies.png']);
    saveas(fig, save_filename);

    close(fig); 
end
