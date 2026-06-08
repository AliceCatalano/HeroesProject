close all; clear;
restoredefaultpath;
addpath '/home/acatalano/Matlab/fieldtrip-20250106';
ft_defaults;
addpath '/home/acatalano/Matlab/eeglab_current/eeglab2026.0.0'
eeglab;
images_path = '/home/acatalano/Desktop/HeroesProject/Elastici';

base_path = '/home/acatalano/Desktop/HeroesProject';
conditions = {'TE1','TE2'};

%% FIGURE 2 Alpha correlation + cluster topography
rs_path = fullfile(base_path,'RestingState');

load(fullfile(rs_path,'grandavg_eo1.mat'));
load(fullfile(rs_path,'grandavg_eo2.mat'));
load(fullfile(rs_path,'Correlation_Tetime_bandSpecific.mat'));
load(fullfile(rs_path,'ROI.mat'));
load(fullfile(base_path,'Elastici/TE1_durations_matrix.mat'));
load(fullfile(base_path,'Elastici/TE2_durations_matrix.mat'));
EEG = pop_loadset('filename', 'LV04_EO_downS_filt.set', 'filepath', '/home/acatalano/Desktop/HeroesData/LV04/RestingState');
%%  BEHAVIOR
mean_TE1 = mean(durations_matrix_TE1, 1, 'omitnan');
mean_TE2 = mean(durations_matrix_TE2, 1, 'omitnan');

time_reduction = mean_TE1 - mean_TE2;   % TE1 − TE2
time_reduction = time_reduction(:);     % column vector
freq = grandavg_cond1.freq;
bands = {'Theta','Alpha','Beta','Gamma'};
freq_ranges = [4 8; 8 14; 15 25; 25 35];
nBands = numel(bands);

EO1_scalp = squeeze(mean(grandavg_cond1.powspctrm, 2, 'omitnan'));
EO2_scalp = squeeze(mean(grandavg_cond2.powspctrm, 2, 'omitnan'));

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

EEG_delta = EO2_band - EO1_band;
bandName = 'Alpha';
clName = 'cluster1';

chan_idx = roi.(bandName).(clName);


y = EEG_delta(:,2);
x = time_reduction;

valid = ~isnan(x) & ~isnan(y);

[r,p] = corr(x(valid),y(valid),'Type','Pearson');

figure;

scatter(x(valid),y(valid),90,'filled')
lsline

xlabel('Time reduction (TE1 - TE2)')
ylabel('\Delta Resting Alpha Power')

title(sprintf('Alpha cluster: r = %.2f, p = %.3f',r,p))

grid on
set(gca,'FontSize',18)

%% figure 1 sesam
for cond = 1:length(conditions)
    condition = conditions{cond};
    filename = [condition '.mat']; 
    load(fullfile(images_path,filename))
end 
%
for s = 1:size(TFRhann_subj.powspctrm,1)

    spec1 = squeeze(nanmean(TFRhann_subj.powspctrm(s,:,:,:),[2 4]));
    spec2 = squeeze(nanmean(TFRhann_subj2.powspctrm(s,:,:,:),[2 4]));

    spectra_TE1(s,:) = spec1;
    spectra_TE2(s,:) = spec2;

end

freq = TFRhann_subj.freq;

% GROUP AVERAGE

mean_TE1 = nanmean(spectra_TE1,1);
mean_TE2 = nanmean(spectra_TE2,1);

sem_TE1 = nanstd(spectra_TE1,[],1) ./ sqrt(size(TFRhann_subj.powspctrm,1));
sem_TE2 = nanstd(spectra_TE2,[],1) ./ sqrt(size(TFRhann_subj.powspctrm,1));

% SMOOTHING

mean_TE1_s = smoothdata(mean_TE1,'gaussian',9);
mean_TE2_s = smoothdata(mean_TE2,'gaussian',9);

sem_TE1_s = smoothdata(sem_TE1,'gaussian',9);
sem_TE2_s = smoothdata(sem_TE2,'gaussian',9);

% PLOT

figure;
hold on;

fill([freq fliplr(freq)], [mean_TE1_s+sem_TE1_s fliplr(mean_TE1_s-sem_TE1_s)], ...
     [0.7 0.8 1],'EdgeColor','none','FaceAlpha',0.3);

fill([freq fliplr(freq)],[mean_TE2_s+sem_TE2_s fliplr(mean_TE2_s-sem_TE2_s)], ...
     [1 0.7 0.7],'EdgeColor','none', 'FaceAlpha',0.3);

% --- mean curves
plot(freq, mean_TE1_s, 'Color', [0.5 0.5 1],'LineWidth',2);

plot(freq, mean_TE2_s, 'Color',[1 0.5 0.5], 'LineWidth',2);

xlabel('Frequency (Hz)');
ylabel('Normalized Power');

title('Normalized Power Spectral Variability');

legend({'TE1 SEM','TE2 SEM','TE1','TE2'});

xlim([2 40]);

grid on;
set(gca,'FontSize',14);