clear, close all
restoredefaultpath;
addpath '/home/acatalano/Matlab/fieldtrip-20250106';
ft_defaults;
addpath '/home/acatalano/Matlab/eeglab_current/eeglab2026.0.0'
eeglab;

%'LV04', 'LV05', 'LV06', 'LV08', 'LV10', 'LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV17','LV18'
subjects = {'LV04', 'LV05', 'LV06', 'LV07','LV08', 'LV09','LV10', 'LV11','LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV17','LV18','LV20'}; 

base_path = '/home/acatalano/Desktop/HeroesData';
images_path = '/home/acatalano/Desktop/HeroesData/Elastici'; 

conditions = {'TE1', 'TE2'};
bands = {'Theta', 'Alpha', 'Beta', 'Gamma'};
freq_ranges = [4 8; 8 14; 15 25; 25 35];

%% Frequency analysis on all frequency and normalization of power distributetd on channels
nSubj = length(subjects);
nBands = length(bands);
EEG_reference = pop_loadset('filename', 'LV04_EO_downS_filt.set', 'filepath', '/home/acatalano/Desktop/HeroesData/LV04/RestingState');

for i = 1:length(subjects)
    subject = subjects{i};
    eegFilePath = fullfile(base_path, subject, '/Elastici');

    % Create a figure for all topoplots (2x4)
    % fig = figure('Name', ['Power Topographies - ' subject], 'Position', [100 100 1200 600]);
    % % Figure 1: all topoplots (bands x conditions) 2x4
    % fig1 = figure('Name', ['Power Topographies (bands x conditions) - ' subject], 'Position', [100 100 1200 600]);
    % 
    % % Figure 2: normalized topographies (1x2, conditions)
    % fig2 = figure('Name', ['Normalized Topographies - ' subject], 'Position', [200 200 1200 400]);
    for cond = 1:length(conditions)
        condition = conditions{cond};
        eeg_filename = [subject '_' condition '_final_epochs.set'];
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
        cfg.taper = 'hann';
        cfg.pad = 'nextpow2';
        cfg.foi = 2:0.5:40;
        cfg.method     = 'mtmconvol';
        cfg.t_ftimwin  = 0.2 * ones(size(cfg.foi));
        cfg.toi        = -2:0.05:2;
        cfg.keeptrials = 'yes';
        cfg.channel = 'EEG';

        TFRhann = ft_freqanalysis(cfg, data);
        eeg_labels = {EEG_reference.chanlocs.labels}';   % EEGLAB reference order
        ft_labels  = TFRhann.label;           % Current FieldTrip order

        % Find matching indices
        [~, reorder_idx] = ismember(eeg_labels, ft_labels);
        
        % Safety check
        if any(reorder_idx == 0)
            error('Channel mismatch between EEGLAB and FieldTrip labels.');
        end
        
        % Reorder power spectrum (chan × freq)
        TFRhann.powspctrm = TFRhann.powspctrm(:,reorder_idx, :,:);
        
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

            bandfrac = (TFRhann.powspctrm(:, :, fs:fe,:) - nanmean(TFRhann.powspctrm(:, :, fs:fe,:),[3 2 4 1]) )./ nanmean(TFRhann.powspctrm(:, :, fs:fe,:),[3 2 4 1]);
            channels_band = squeeze(nanmean(bandfrac, [1 3 4])); % chan × 1
            
            % Ensure row vector

            % figure(fig1);
            % subplot(2,4,(cond-1)*length(bands) + b);
            % topoplot(channels_band, EEG.chanlocs, 'electrodes', 'on', 'gridscale', 100, 'headrad', 0.65);
            % colorbar;
            % title([bands{b} ' - ' condition]);
            % save_filen1 = fullfile(images_path, [subject '_TE_Topographies.png']);
            % saveas(fig1, save_filen1);
        end
         
        % Compute average power across channels for each frequency bin
        % mean across channels (per trial, freq, time)
        mean_chan = nanmean(TFRhann.powspctrm, 2);  
        % dims: rpt × 1 × freq × time
        % normalize
        pow_norm = (TFRhann.powspctrm - mean_chan) ./ mean_chan;
        TFRhann_norm = TFRhann;
        TFRhann_norm.powspctrm = pow_norm;
        pow_standard = (TFRhann.powspctrm(:,:,:,:) - nanmean(TFRhann.powspctrm(:,:, :, :), [1 2 3 4])) ./ nanmean(TFRhann.powspctrm(:,:, :, :), [1 2 3 4]);
        size(pow_standard)    
        if cond ==1 
            all_TE1_norm = TFRhann_norm;
            TE1_freqchange(i,:,:,:,:) = pow_standard;
            save(fullfile(images_path, 'TE1_freqchange.mat'), 'TE1_freqchange', 'subjects', '-v7.3');
            size(TE1_freqchange)
        else
            all_TE2_norm = TFRhann_norm;
            TE2_freqchange(i,:,:,:,:) = pow_standard;
            save(fullfile(images_path, 'TE2_freqchange.mat'), 'TE2_freqchange', 'subjects', '-v7.3');
        end

        cfg1 = [];
        cfg1.keeptrials    = 'no'; % estimate single trial power (useful for fourier data) (default = 'no')
        cfg1.channel       = 'all';
        cfg1.frequency     = 'all';
        cfg1.latency       = [-0.4 1];
        % ===== Store per fare cluster based. 
        if cond == 1
            [freq] = ft_freqdescriptives(cfg1, TFRhann_norm);
            % cfg2 = [];
            % cfg2.keepindividual = 'yes';  % Keep individual subject data for later statistical comparison
            % grandavg_cond1 = ft_freqgrandaverage(cfg2, freq);
            TFRhann_subj.dimord = 'subj_chan_freq_time';
            TFRhann_subj.powspctrm(i, :, :, :) = freq.powspctrm;
            TFRhann_subj.elec = TFRhann_norm.elec;
            TFRhann_subj.label = freq.label;
            TFRhann_subj.time = freq.time;
            TFRhann_subj.cfg = freq.cfg;
            TFRhann_subj.freq = freq.freq;
            all_TE1_norm = TFRhann_subj;
        else
            [freq] = ft_freqdescriptives(cfg1, TFRhann_norm);
            % cfg2 = [];
            % cfg2.keepindividual = 'yes';  % Keep individual subject data for later statistical comparison
            %grandavg_cond2 = ft_freqgrandaverage(cfg2, freq);
            TFRhann_subj2.dimord = 'subj_chan_freq_time';
            TFRhann_subj2.powspctrm(i,1:size(freq.powspctrm,1), 1:size(freq.powspctrm,2), 1:size(freq.powspctrm,3)) = freq.powspctrm;
            TFRhann_subj2.elec = TFRhann_norm.elec;
            TFRhann_subj2.label = freq.label;
            TFRhann_subj2.time = freq.time;
            TFRhann_subj2.cfg = freq.cfg;
            TFRhann_subj2.freq = freq.freq;
            all_TE2_norm = TFRhann_subj;
            
        end
        
        % Optionally, divide by the mean if you want relative (% change)
        %bandpow_norm = bandpow_norm ./ repmat(mean_scalp, size(bandpow,1), 1);
        
        % Average across frequencies in this band
        channels_band = squeeze(nanmean(pow_norm, [1 3 4]));
        % figure(fig2);
        % subplot(1, length(conditions), cond);
        % topoplot(channels_band, EEG.chanlocs, 'electrodes', 'on', 'gridscale', 100, 'headrad', 0.65);
        % colorbar;
        % title(['Topographies - ' subject ' - ' condition]);
        % save_filen2 = fullfile(images_path, [subject '_TE_Topographies.png']);
        % saveas(fig2, save_filen2);

    end

    % sgtitle(['Topographies - ' subject]);
    % save_filename = fullfile(images_path, [subject '_TE_TopographiesChannelNorm.png']);
    % saveas(fig, save_filename);
    % close(fig); 
end
% save(fullfile(images_path, 'TE1_ERD_Matrix.mat'), 'TE1_ERD_Matrix', 'subjects', '-v7.3');
% save(fullfile(images_path, 'TE2_freqchange.mat'), 'TE2_freqchange', 'subjects', '-v7.3');

