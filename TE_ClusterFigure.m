clear, close all
restoredefaultpath;
addpath '/home/acatalano/Matlab/fieldtrip-20250106';
ft_defaults;
addpath '/home/acatalano/Matlab/eeglab_current/eeglab2026.0.0'
eeglab;

subjects = {'LV04', 'LV05', 'LV06', 'LV07','LV08', 'LV10', 'LV11','LV12', 'LV14', 'LV15', 'LV16', 'LV17','LV18','LV20'};

base_path   = '/home/acatalano/Desktop/HeroesData/Elastici';
images_path = '/home/acatalano/Desktop/HeroesData/Elastici/Images';

conditions  = {'TE1','TE2'};
bands       = {'Theta','Alpha','Beta','Gamma'};
freq_ranges = [4 8; 8 14; 15 25; 25 35];

% Load condition data
for cond = 1:length(conditions)
    load(fullfile(base_path, [conditions{cond} '.mat']));
end

% Load chanlocs
EEG = pop_loadset('filename','LV04_EO_downS_filt.set', ...
                  'filepath','/home/acatalano/Desktop/HeroesData/LV04/RestingState');

%% Time windows
time_labels = {'[-0.4 -0.2s]','[-0.2 0s]','[0 0.2s]', '[0.2 0.4s]','[0.4 0.6s]','[0.6 0.8s]','[0.8 1s]'};
time_idx    = [1 5; 5 9; 9 13; 13 17; 17 21; 21 25; 25 29];

nBands = length(bands);
nTimes = size(time_idx, 1);
subj   = 14;

%% Precompute neighbours once (same sensor layout for all)
Te1_tmp        = TFRhann_subj;
Te1_tmp.dimord = 'subj_chan_freq';
cfg_neighb               = [];
cfg_neighb.method        = 'distance';
cfg_neighb.neighbourdist = 1;
neighbours = ft_prepare_neighbours(cfg_neighb, Te1_tmp);

%% Design matrix (constant across all tests)
design      = zeros(2, 2*subj);
design(1,:) = [1:subj 1:subj];
design(2,:) = [ones(1,subj) 2*ones(1,subj)];

%% Run all band × time permutation tests
stat_all = cell(nBands, nTimes);

for b = 1:nBands
    for tw = 1:nTimes

        % Collapse time window into mean
        Te1 = TFRhann_subj;
        Te2 = TFRhann_subj2;
        Te1.dimord = 'subj_chan_freq';
        Te2.dimord = 'subj_chan_freq';
        Te1.powspctrm = nanmean(Te1.powspctrm(:,:,:, time_idx(tw,1):time_idx(tw,2)), 4);
        Te2.powspctrm = nanmean(Te2.powspctrm(:,:,:, time_idx(tw,1):time_idx(tw,2)), 4);

        cfg                  = [];
        cfg.channel          = 'EEG';
        cfg.avgovertime      = 'yes';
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
        cfg.neighbours       = neighbours;
        cfg.design           = design;
        cfg.uvar             = 1;
        cfg.ivar             = 2;

        stat_all{b, tw} = ft_freqstatistics(cfg, Te2, Te1);
        fprintf('Done: %s | %s\n', bands{b}, time_labels{tw});
    end
end

%% ---- Build figure ----
fig = figure('Color','w','Units','normalized','Position',[0 0 1 0.88]);

cmap     = jet(256);
clim_val = [-5 5];
markerSz = 5;

% Tighten subplot spacing
hspace = 0.01;   % horizontal gap between columns
vspace = 0.06;   % vertical gap between rows
left_margin  = 0.08;
right_margin = 0.10;   % leave room for colorbar
top_margin   = 0.08;
bot_margin   = 0.05;

panel_w = (1 - left_margin - right_margin - hspace*(nTimes-1)) / nTimes;
panel_h = (1 - top_margin  - bot_margin  - vspace*(nBands-1)) / nBands;

for b = 1:nBands
    for tw = 1:nTimes

        % Compute panel position [left bottom width height]
        left   = left_margin  + (tw-1)*(panel_w + hspace);
        bottom = 1 - top_margin - b*(panel_h) - (b-1)*vspace;

        ax = axes('Position', [left bottom panel_w panel_h]); %#ok<LAXES>

        stat   = stat_all{b, tw};

        % Collect significant cluster channels
        nonzero_channelsN = [];
        nonzero_channelsP = [];
        if isfield(stat,'negclusterslabelmat') && ~isempty(stat.negclusterslabelmat)
            nonzero_channelsN = find(any(stat.negclusterslabelmat ~= 0, 2));
        end
        if isfield(stat,'posclusterslabelmat') && ~isempty(stat.posclusterslabelmat)
            nonzero_channelsP = find(any(stat.posclusterslabelmat ~= 0, 2));
        end
        sig_el = [nonzero_channelsN(:); nonzero_channelsP(:)];

        % Draw topoplot
        if ~isempty(sig_el)
            topoplot(stat.stat, EEG.chanlocs, 'gridscale',  150,'headrad',    0.61, 'electrodes', 'off','maplimits',  clim_val,'colormap',   cmap, ...
                     'emarker2',   {sig_el, 'o', [0 0 0], markerSz, 1});
        else
            topoplot(stat.stat, EEG.chanlocs,'gridscale',  150,  'headrad', 0.61,'electrodes', 'off', 'maplimits',  clim_val,'colormap',   cmap);
        end

        % Column headers on top row
        if b == 1
            title(ax, time_labels{tw},  'FontSize', 7.5, 'FontWeight', 'bold', 'Units', 'normalized','Position', [0.5 1.04 0]);
        end

        % Row labels on leftmost column
        if tw == 1
            ylabel(ax,  bands{b},  'Position', [0 0 0], 'FontSize', 8, 'FontWeight', 'bold',   'Rotation', 0, 'HorizontalAlignment', 'right','VerticalAlignment',   'middle');
        end
    end
end

% Shared colorbar on the right
cb_ax = axes('Position', [1-right_margin+0.02, bot_margin, 0.018, 1-top_margin-bot_margin]);
colormap(cb_ax, cmap);
cb = colorbar(cb_ax, 'eastoutside');
caxis(cb_ax, clim_val);           % works on all MATLAB versions
cb.Label.String   = 'T-statistic (TE2 > TE1)';
cb.Label.FontSize = 10;
cb.FontSize       = 9;
axis(cb_ax, 'off');

%% Super-title
annotation('textbox', [0 0.97 1 0.03], ...
           'String',     'Cluster-based permutation test: TE2 vs TE1',  'FontSize',   13,  'FontWeight', 'bold', ...
           'HorizontalAlignment', 'center',  'EdgeColor',  'none');

%% Save high-res PNG
if ~exist(images_path, 'dir'), mkdir(images_path); end
exportgraphics(fig, fullfile(images_path, 'ClusterTopo_BandxTime.png'),'Resolution', 300);
disp('Figure saved to Images folder.');
%%
figure('Color','w','Position',[200 200 800 350]);

beta_tw = [2 3];

titles = {'Beta: -0.2 to 0 s','Beta: 0 to 0.2 s'};

for k = 1:2

    stat = stat_all{3,beta_tw(k)};

    subplot(1,2,k)

    nonzero_channelsN = [];
    nonzero_channelsP = [];

    if isfield(stat,'negclusterslabelmat') && ~isempty(stat.negclusterslabelmat)
        nonzero_channelsN = find(any(stat.negclusterslabelmat ~= 0,2));
    end

    if isfield(stat,'posclusterslabelmat') && ~isempty(stat.posclusterslabelmat)
        nonzero_channelsP = find(any(stat.posclusterslabelmat ~= 0,2));
    end

    sig_el = [nonzero_channelsN(:); nonzero_channelsP(:)];

    if ~isempty(sig_el)

        topoplot(stat.stat,EEG.chanlocs, ...
            'gridscale',150, ...
            'headrad',0.61, ...
            'electrodes','off', ...
            'maplimits',[-5 5], ...
            'emarker2',{sig_el,'o',[0 0 0],6,1});

    else

        topoplot(stat.stat,EEG.chanlocs,'gridscale',150, ...
            'headrad',0.61, ...
            'electrodes','off', ...
            'maplimits',[-5 5]);

    end

    title(titles{k},'FontSize',18)

end

colormap(jet)
cb = colorbar;
cb.Position = [0.92 0.15 0.02 0.7];
cb.Label.String = 'T-statistic';
cb.Label.FontSize = 18;
cb.FontSize = 18;

sgtitle('Significant Beta Clusters: TE2 vs TE1','FontSize',18)