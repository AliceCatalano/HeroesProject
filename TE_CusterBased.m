clear, close all
restoredefaultpath;
addpath '/home/acatalano/Documents/fieldtrip-20241219';
ft_defaults;
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0';
eeglab;

subjects = {'LV04', 'LV05', 'LV06', 'LV07','LV08', 'LV09','LV10', 'LV11','LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV17','LV18','LV20'}; 

base_path = '/home/acatalano/Desktop/HeroesData/Elastici';
images_path = 'home/acatalano/Desktop/HeroesData/Elastici/Images'; 

conditions = {'TE1', 'TE2'};
bands = {'Theta', 'Alpha', 'Beta', 'Gamma'};
freq_ranges = [4 8; 8 14; 15 25; 25 35];
stats = cell(length(bands),1);
Clusterstatistic = struct();
for cond = 1:length(conditions)
    condition = conditions{cond};
    filename = [condition '.mat']; 
    load(fullfile(base_path,filename))
end 

% cfg = [];
% cfg.keepindividual = 'yes';  % Keep individual subject data for later statistical comparison
% grandavg_cond1 = ft_freqgrandaverage(cfg, TFRhann_subj);
% grandavg_cond2 = ft_freqgrandaverage(cfg, TFRhann_subj2);
% grandavg_cond1.elec = TFRhann_subj.elec;
% grandavg_cond2.elec = TFRhann_subj.elec;

EEG = pop_loadset('filename', 'LV04_EO_downS_filt.set', 'filepath', '/home/acatalano/Desktop/HeroesData/LV04/RestingState');
%%
Te1_notime = TFRhann_subj;
Te2_notime= TFRhann_subj2;

Te1_notime.dimord = 'subj_chan_freq';
Te2_notime.dimord = 'subj_chan_freq';

% Te1_notime.powspctrm = nanmean(Te1_notime.powspctrm(:,:,:,1:5),4);  % 1:5 = [-0.4s -0.2s]
% Te2_notime.powspctrm = nanmean(Te2_notime.powspctrm(:,:,:,1:5),4);

Te1_notime.powspctrm = nanmean(Te1_notime.powspctrm(:,:,:,5:9),4);  % 5:9 = [-0.2s 0s]
Te2_notime.powspctrm = nanmean(Te2_notime.powspctrm(:,:,:,5:9),4);
% 
% Te1_notime.powspctrm = nanmean(Te1_notime.powspctrm(:,:,:,9:13),4);  % 9:13 = [0s 0.2s]
% Te2_notime.powspctrm = nanmean(Te2_notime.powspctrm(:,:,:,9:13),4);
% 
% Te1_notime.powspctrm = nanmean(Te1_notime.powspctrm(:,:,:,13:17),4);  % 13:17 = [0.2s 0.4s]
% Te2_notime.powspctrm = nanmean(Te2_notime.powspctrm(:,:,:,13:17),4);
% 
% Te1_notime.powspctrm = nanmean(Te1_notime.powspctrm(:,:,:,17:21),4);  % 17:21 = [0.4s 0.6s]
% Te2_notime.powspctrm = nanmean(Te2_notime.powspctrm(:,:,:,17:21),4);
% 
% Te1_notime.powspctrm = nanmean(Te1_notime.powspctrm(:,:,:,21:25),4);  % 21:25 = [0.6s 0.8s]
% Te2_notime.powspctrm = nanmean(Te2_notime.powspctrm(:,:,:,21:25),4);
% 
% Te1_notime.powspctrm = nanmean(Te1_notime.powspctrm(:,:,:,25:29),4);  % 25:29 = [0.8s 1s]
% Te2_notime.powspctrm = nanmean(Te2_notime.powspctrm(:,:,:,25:29),4);

%% Prepare data for cluster-based permutation test
bands = {'Theta', 'Alpha', 'Beta', 'Gamma'};
freq_ranges = [4 8; 8 14; 15 25; 25 35];
time_windows = -0.4:0.2:1;
for b = 1:length(bands)
    % for tw = 1:length(time_windows)-1
    % 
    %     t_start = time_windows(tw);
    %     t_end   = time_windows(tw+1);
    % 
        % fprintf('\n=== %s | %.1f–%.1f s ===\n', bands{b}, t_start, t_end);
        
        cfg = [];
        cfg.channel          = 'EEG';
        % cfg.latency          = [t_start t_end];   %  restrict time
        cfg.avgovertime      = 'yes';             %  collapse time
        cfg.frequency        = [freq_ranges(b,1) freq_ranges(b,2)];
        cfg.avgoverfreq      = 'yes';
        
        cfg.method           = 'montecarlo';
        cfg.statistic        = 'ft_statfun_depsamplesT';
        cfg.correctm         = 'cluster';
        cfg.clusteralpha     = 0.01;
        cfg.clusterstatistic = 'maxsum';
        cfg.minnbchan        = 3;
        cfg.tail             = 0;
        cfg.clustertail      = 0;
        cfg.numrandomization = 1000;
        
        cfg_neighb = [];
        cfg_neighb.method = 'distance'; 
        cfg_neighb.neighbourdist = 1; 
        cfg.neighbours = ft_prepare_neighbours(cfg_neighb, Te1_notime);
        
        % design
        subj = 14;
        design = zeros(2,2*subj);
        
        design(1,:) = [1:subj 1:subj];
        design(2,:) = [ones(1,subj) 2*ones(1,subj)];
        
        cfg.design = design;
        cfg.uvar   = 1;
        cfg.ivar   = 2;
        
        % stats
        stat = ft_freqstatistics(cfg, Te2_notime, Te1_notime);
        % store
        Clusterstatistic.(bands{b})= stat;
        % Initialize so variables always exist
        nonzero_channelsN = [];
        nonzero_channelsP = [];
        if isfield(stat, 'negclusterslabelmat') && ~isempty(stat.negclusterslabelmat)
            %[row, col, col2] = ind2sub([64,1,21],find(any(stat.negclusterslabelmat ~= 0, 2)));
            nonzero_channelsN = find(any(stat.negclusterslabelmat ~= 0, 2));
        end
        if isfield(stat, 'posclusterslabelmat') && ~isempty(stat.posclusterslabelmat)
            %[row, col, col2] = ind2sub([64,1,21],find(any(stat.posclusterslabelmat ~= 0, 2)));
            nonzero_channelsP = find(any(stat.posclusterslabelmat ~= 0, 2));
        end
        el = [nonzero_channelsN(:); nonzero_channelsP(:)];
        figure;
        topoplot(stat.stat, EEG.chanlocs, 'gridscale', 100, 'headrad', 0.61, 'electrodes', 'off', 'maplimits', [-5 5], 'emarker2', {el, 'o', [0 0 0], 5, 1});
        title(sprintf('Cluster test: %s band (%d–%d Hz)', bands{b}, freq_ranges(b,1), freq_ranges(b,2)));
        colorbar;
        
    % end
    
    % ---- Plot results ----
    % figure;
    % cfg_plot = [];
    % cfg_plot.parameter = 'stat';
    % cfg_plot.alpha = 0.05;
    % cfg_plot.zlim = [-5 5];
    % layout = 'Layout.mat';
    % ft_clusterplot(cfg_plot, stat);
    % 
end

%% Across subjects, is the mean power (averaged across frequencies) in EO2 different from EO1?

% eo1=nanmean(grandavg_cond1.powspctrm(:,:,:),3); %[sbj, chn, freq]
% eo2=nanmean(grandavg_cond2.powspctrm(:,:,:),3); %[sbj, chn, freq]
% [H,P,CI,STATS] = ttest(eo2, eo1);
% figure;
% topoplot(STATS.tstat, EEG.chanlocs, 'gridscale', 100, 'headrad', 0.61, 'electrodes', 'off', 'maplimits', [-5 5]); 
% cbar =  colorbar;
% ylabel(cbar, 'T-values');  
% title('T-values Topography - eo2 - eo1');
% 
% % In Gamma found 1 negative clusters in observed data <0.01 with
% % 15electrodes