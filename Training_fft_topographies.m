clear;
close all;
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
nSubj = length(subjects);
nBands = length(bands);
nLevels = 5;
nRepsPerLevel = 10;
EEG_reference = pop_loadset('filename', 'LV04_EO_downS_filt.set', 'filepath', '/home/acatalano/Desktop/HeroesData/LV04/RestingState');

load(fullfile(images_path, 'Tfr_allSbj.mat'));
% Training_allSbjMatrix: subj(15) × trials(50) × chan(63) × freq(77) × time(121)

freq_vec = 2:0.5:40;
time_vec = -1:0.05:5;

% trials are ordered: level 1 = trials 1:10, level 2 = trials 11:20, etc.
% mean over subjects (dim1) and repetitions within each level
% result: level × chan × freq × time
mean_subj_Training = zeros(nLevels, size(Training_allSbjMatrix,3), size(Training_allSbjMatrix,4), size(Training_allSbjMatrix,5));
for lv = 1:nLevels
    lv_trials = (lv-1)*nRepsPerLevel + 1 : lv*nRepsPerLevel;
    mean_subj_Training(lv,:,:,:) = squeeze(nanmean(nanmean(Training_allSbjMatrix(:, lv_trials, :, :, :), 2), 1));
end
fprintf('mean_subj_Training size: %s\n', num2str(size(mean_subj_Training)));

mp = get(0, 'MonitorPositions');
if size(mp,1) >= 3
    mid_screen = mp(2,:);
elseif size(mp,1) == 2
    mid_screen = mp(2,:);
else
    mid_screen = mp(1,:);
end
fig_x = mid_screen(1);
fig_y = mid_screen(2);
fig_w = mid_screen(3);
fig_h = mid_screen(4);

level_labels = {'Level 1','Level 2','Level 3','Level 4','Level 5'};
chanlocs = EEG_reference.chanlocs;
band_colormaps = {'jet','parula','hot','cool'};

topodata = cell(nBands, nLevels);
for b = 1:nBands
    fs = find(freq_vec >= freq_ranges(b,1), 1, 'first');
    fe = find(freq_vec <= freq_ranges(b,2), 1, 'last');
    for lv = 1:nLevels
        slice = squeeze(mean_subj_Training(lv, :, fs:fe, :));
        topo_vec = nanmean(nanmean(slice, 3), 2);
        topodata{b, lv} = topo_vec(:);
    end
end

clim_per_band = zeros(nBands, 2);
for b = 1:nBands
    band_vals = [];
    for lv = 1:nLevels
        band_vals = [band_vals; topodata{b,lv}(:)];
    end
    band_vals = band_vals(isfinite(band_vals));
    bmax = max(abs(band_vals));
    if isempty(bmax) || bmax == 0; bmax = 1; end
    clim_per_band(b,:) = [-bmax, bmax];
    fprintf('Band %-6s limits: [%.4f, %.4f]\n', bands{b}, -bmax, bmax);
end

fig = figure('Name', 'Training - Power Topographies');
set(fig, 'Position', [fig_x, fig_y, fig_w, fig_h]);
set(fig, 'Color', 'w');

nRows = nBands;
nCols = nLevels;
left_margin = 0.10;
right_margin = 0.02;
bottom_margin = 0.06;
top_margin = 0.10;
h_gap = 0.005;
v_gap = 0.025;
band_title_w = 0.03;
cb_w = 0.015;
cb_gap = 0.005;
topo_left = left_margin + band_title_w + cb_w + cb_gap;
topo_right = 1 - right_margin;
topo_width = topo_right - topo_left;
ax_w = (topo_width - (nCols-1)*h_gap) / nCols;
ax_h = (1 - bottom_margin - top_margin - (nRows-1)*v_gap) / nRows;

for b = 1:nRows
    y_bot = 1 - top_margin - b*(ax_h + v_gap) + v_gap;

    annotation(fig, 'textbox', [left_margin - band_title_w - 0.005, y_bot, band_title_w, ax_h], 'String', bands{b}, 'FontSize', 13, 'FontWeight', 'bold', 'Rotation', 90, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'EdgeColor', 'none', 'FitBoxToText', 'off');

    cb_pos = [left_margin - 0.005, y_bot, cb_w, ax_h];
    cb_ax = axes('Parent', fig, 'Position', cb_pos);
    imagesc(cb_ax, [0 1], clim_per_band(b,:), reshape(linspace(clim_per_band(b,1), clim_per_band(b,2), 64), [], 1));
    colormap(cb_ax, band_colormaps{b});
    clim(cb_ax, clim_per_band(b,:));
    cb = colorbar(cb_ax, 'Location', 'West');
    cb.Position = cb_pos;
    cb.FontSize = 8;
    cb.Ticks = [clim_per_band(b,1), 0, clim_per_band(b,2)];
    cb.TickLabels = {sprintf('%.2f', clim_per_band(b,1)), '0', sprintf('%.2f', clim_per_band(b,2))};
    axis(cb_ax, 'off');

    for lv = 1:nCols
        x_pos = topo_left + (lv-1)*(ax_w + h_gap);
        ax = axes('Parent', fig, 'Position', [x_pos, y_bot, ax_w, ax_h]);
        topoplot(topodata{b, lv}, chanlocs, 'electrodes', 'on', 'gridscale', 150, 'headrad', 0.65, 'maplimits', clim_per_band(b,:));
        colormap(ax, band_colormaps{b});
        if b == 1; title(level_labels{lv}, 'FontSize', 11, 'FontWeight', 'bold'); end
    end
end

sgtitle('Training — Power Topographies per Level and Band', 'FontSize', 14, 'FontWeight', 'bold');
save_fig = fullfile(images_path, 'Training_Topographies.png');
exportgraphics(fig, save_fig, 'Resolution', 300);
fprintf('Saved: %s\n', save_fig);