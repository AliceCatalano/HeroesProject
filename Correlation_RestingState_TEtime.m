clear; close all; clc;

% Paths
base_path = '/home/acatalano/Desktop/HeroesData';
rs_path   = fullfile(base_path, 'RestingState');
addpath('/home/acatalano/Documents/fieldtrip-20241219');
ft_defaults;

load(fullfile(rs_path, 'RestingStateEO1_powspctrm_subjXchanXfreq.mat')); % EO1
load(fullfile(rs_path, 'RestingStateEO2_powspctrm_subjXchanXfreq.mat')); % EO2
load(fullfile(rs_path, 'EO1.mat')); % EO1
% Expected dimensions:
% EO1, EO2 → [nSubjects x nChannels x nFreqs]

load(fullfile(base_path, 'durations_TE1_TE2_struct.mat'));  

mean_TE1 = mean(durations_matrix_TE1, 1, 'omitnan');
mean_TE2 = mean(durations_matrix_TE2, 1, 'omitnan');

time_reduction = mean_TE1 - mean_TE2;   % TE1 − TE2
time_reduction = time_reduction(:);     % column vector

bands = {'Theta','Alpha','Beta','Gamma'};
freq_ranges = [4 8; 8 14; 15 25; 25 35];
nBands = numel(bands);

%%
% Average across channels → subjects × frequencies
freq = all_data_cond1{1,1}.freq;
EO1_scalp = squeeze(mean(RestingStateEO1_allSbjMatrix, 2, 'omitnan'));
EO2_scalp = squeeze(mean(RestingStateEO2_allSbjMatrix, 2, 'omitnan'));

nSubjects = size(EO1_scalp, 1);

EO1_band = NaN(nSubjects, nBands);
EO2_band = NaN(nSubjects, nBands);

%Band-limited power per subject
for b = 1:nBands
    fmin = freq_ranges(b,1);
    fmax = freq_ranges(b,2);

    fs = find(freq >= fmin, 1, 'first');
    fe = find(freq <= fmax, 1, 'last');

    EO1_band(:,b) = mean(EO1_scalp(:,fs:fe), 2, 'omitnan');
    EO2_band(:,b) = mean(EO2_scalp(:,fs:fe), 2, 'omitnan');
end

EEG_delta = EO2_band - EO1_band;  % subjects × bands

%%
fprintf('\nCorrelation: Time reduction vs Resting-state EEG change\n');

for b = 1:nBands
    x = time_reduction;
    y = EEG_delta(:,b);

    valid = ~isnan(x) & ~isnan(y);

    [r,p] = corr(x(valid), y(valid), 'Type','Pearson');

    fprintf('%s band: r = %.3f, p = %.4f (n=%d)\n', ...
        bands{b}, r, p, sum(valid));

    % Plot
    figure;
    scatter(x(valid), y(valid), 60, 'filled');
    lsline;
    xlabel('Time reduction (TE1 − TE2) [s]');
    ylabel('Δ Resting Power (EO2 − EO1)');
    title(sprintf('%s band: r = %.2f, p = %.3f', bands{b}, r, p));
    grid on;
end
% Correlation: Time reduction vs Resting-state EEG change
% Theta band: r = -0.234, p = 0.3840 (n=16)
% Alpha band: r = 0.338, p = 0.2003 (n=16)
% Beta band: r = -0.028, p = 0.9176 (n=16)
% Gamma band: r = 0.033, p = 0.9029 (n=16)
% We did not find significant correlations between behavioral improvement
% and resting-state EEG power changes at the whole-scalp level. Alpha band (r = 0.34) is the only effect worth discussing
% With n = 16:
% r ≈ 0.33 is a medium effect
% Power is low (≈ 35–40%)
% This means: The effect is not strong enough to be detected reliably with this sample size, but it is directionally meaningful.