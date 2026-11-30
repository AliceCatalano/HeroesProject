clear; close all;
restoredefaultpath;
addpath '/home/acatalano/Matlab/fieldtrip-20250106';
ft_defaults;
addpath '/home/acatalano/Matlab/eeglab_current/eeglab2026.0.0'
eeglab;

conditions = {'TE1', 'TE2'};
bands = {'Theta', 'Alpha', 'Beta', 'Gamma'};
subjects = {'LV04', 'LV05', 'LV06', 'LV07','LV08', 'LV09','LV10', 'LV11','LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV17','LV18','LV20'}; 
freq_ranges = [4 8; 8 14; 15 25; 25 35];
nSubj  = length(subjects);
nBands = length(bands);
images_path  = '/home/acatalano/Desktop/HeroesData/Elastici'; 
EEG_reference = pop_loadset('filename', 'LV04_EO_downS_filt.set', ...
                'filepath', '/home/acatalano/Desktop/HeroesData/LV04/RestingState');

load(fullfile(images_path,'TE1_freqchange.mat'));
load(fullfile(images_path,'TE2_freqchange.mat'));

%% Dimensions: subj(16) × level(5) × chan(63) × freq(77) × time(81)
nLevels = size(TE1_freqchange, 2);
nChans  = size(TE1_freqchange, 3);
nFreq   = size(TE1_freqchange, 4);
nTime   = size(TE1_freqchange, 5);

freq_vec = 2:0.5:40;
time_vec = -2:0.05:2;

fprintf('Dims — nSubj:%d | nLevels:%d | nChan:%d | nFreq:%d | nTime:%d\n', nSubj, nLevels, nChans, nFreq, nTime);

%% Grand average across subjects (dim 1)
% Result: level(5) × chan(63) × freq(77) × time(81)
grandavg_TE1 = squeeze(nanmean(TE1_freqchange, 1));
grandavg_TE2 = squeeze(nanmean(TE2_freqchange, 1));

%% Settings
level_labels = {'Level 1','Level 2','Level 3','Level 4','Level 5'};
chanlocs     = EEG_reference.chanlocs;

%% Screen setup — middle monitor
mp = get(0, 'MonitorPositions');
if size(mp,1) >= 3
    mid_screen = mp(2,:);
elseif size(mp,1) == 2
    mid_screen = mp(2,:);
else
    mid_screen = mp(1,:);
end
fig_x      = mid_screen(1);
fig_y      = mid_screen(2);
fig_width  = mid_screen(3);
fig_height = mid_screen(4);

%% Compute topodata: {cond}{band, level} = chan × 1
topodata = cell(1,2);

for cond = 1:2
    if cond == 1
        gavg = grandavg_TE1;
    else
        gavg = grandavg_TE2;
    end

    topodata{cond} = cell(nBands, nLevels);

    for b = 1:nBands
        fs = find(freq_vec >= freq_ranges(b,1), 1, 'first');
        fe = find(freq_vec <= freq_ranges(b,2), 1, 'last');

        for lv = 1:nLevels
            slice    = squeeze(gavg(lv, :, fs:fe, :));  % chan × nF × time
            topo_vec = nanmean(nanmean(slice, 3), 2);   % chan × 1
            topodata{cond}{b, lv} = topo_vec(:);
        end
    end
end

%% Compute ONE color limit PER BAND (shared across TE1 and TE2)
clim_per_band = zeros(nBands, 2);

for b = 1:nBands
    band_vals = [];
    for cond = 1:2
        for lv = 1:nLevels
            v = topodata{cond}{b, lv};
            band_vals = [band_vals; v(:)]; %#ok<AGROW>
        end
    end
    band_vals = band_vals(isfinite(band_vals));
    bmax = max(abs(band_vals));
    if isempty(bmax) || bmax == 0
        bmax = 1;
    end
    clim_per_band(b,:) = [-bmax, bmax];
    fprintf('Band %-6s color limits: [%.4f, %.4f]\n', bands{b}, -bmax, bmax);
end

%% Plot — one figure per condition
cond_names = {'TE1','TE2'};

% Choose a colormap per band (visually distinct)
band_colormaps = {'jet', 'parula', 'hot', 'cool'};

for cond = 1:2
    fig = figure('Name', [cond_names{cond} ' - Power Topographies']);
    set(fig, 'Position', [fig_x, fig_y, fig_width, fig_height]);
    set(fig, 'Color', 'w');

    nRows = nBands;   % 4
    nCols = nLevels;  % 5

    % Layout margins
    left_margin   = 0.10;   % wider left for band title + colorbar
    right_margin  = 0.02;
    bottom_margin = 0.06;
    top_margin    = 0.10;
    h_gap         = 0.005;
    v_gap         = 0.025;

    % Extra space on left of each row for: band title + colorbar
    band_title_w  = 0.03;   % width for rotated band name text
    cb_w          = 0.015;  % colorbar width
    cb_gap        = 0.005;  % gap between colorbar and topoplots

    % Available width for topo axes after left margin, band title, colorbar
    topo_left   = left_margin + band_title_w + cb_w + cb_gap;
    topo_right  = 1 - right_margin;
    topo_width  = topo_right - topo_left;

    ax_w = (topo_width - (nCols-1)*h_gap) / nCols;
    ax_h = (1 - bottom_margin - top_margin - (nRows-1)*v_gap) / nRows;

    for b = 1:nRows

        % ── Row y position (top = band 1) ──
        y_bot = 1 - top_margin - b*(ax_h + v_gap) + v_gap;
        y_mid = y_bot + ax_h/2;

        % ── Set colormap for this band on the figure ──
        % We'll use axes-level colormaps via colormap(ax, ...) on each topo ax

        % ── Band name: vertical text on far left ──
        annotation(fig, 'textbox', ...
            [left_margin - band_title_w - 0.005, y_bot, band_title_w, ax_h], ...
            'String',              bands{b}, ...
            'FontSize',            13, ...
            'FontWeight',          'bold', ...
            'Rotation',            90, ...
            'HorizontalAlignment', 'center', ...
            'VerticalAlignment',   'middle', ...
            'EdgeColor',           'none', ...
            'FitBoxToText',        'off');

        % ── Colorbar for this band row ──
        cb_x   = left_margin - 0.005;
        cb_pos = [cb_x, y_bot, cb_w, ax_h];

        cb_ax = axes('Parent', fig, 'Position', cb_pos);
        % Draw a dummy image to attach colormap + colorbar
        imagesc(cb_ax, [0 1], clim_per_band(b,:), reshape(linspace(clim_per_band(b,1), clim_per_band(b,2), 64), [], 1));
        colormap(cb_ax, band_colormaps{b});
        clim(cb_ax, clim_per_band(b,:));
        cb = colorbar(cb_ax, 'Location', 'West');
        cb.Position  = cb_pos;
        cb.FontSize  = 8;
        cb.Ticks     = [clim_per_band(b,1), 0, clim_per_band(b,2)];
        cb.TickLabels = {sprintf('%.2f',clim_per_band(b,1)), '0', ...
                         sprintf('%.2f',clim_per_band(b,2))};
        axis(cb_ax, 'off');

        % ── Topoplot axes ──
        for lv = 1:nCols
            x_pos = topo_left + (lv-1)*(ax_w + h_gap);

            ax = axes('Parent', fig, 'Position', [x_pos, y_bot, ax_w, ax_h]); %#ok<LAXES>

            topoplot(topodata{cond}{b, lv}, chanlocs,'electrodes','on','gridscale',150,'headrad',0.65,'maplimits',  clim_per_band(b,:));

            % Apply band-specific colormap to this topoplot axes
            colormap(ax, band_colormaps{b});

            % Column header on top row only
            if b == 1
                title(level_labels{lv}, 'FontSize', 11, 'FontWeight', 'bold');
            end
        end
    end

    % ── Super title ──
    sgtitle([cond_names{cond} ' — Grand Average Power Topographies'], 'FontSize', 14, 'FontWeight', 'bold');

    % ── Save ──
    save_fig = fullfile(images_path, [cond_names{cond} '_GrandAvg_Topographies.png']);
    exportgraphics(fig, save_fig, 'Resolution', 300);
    fprintf('Saved: %s\n', save_fig);
end