clear; close all; clc;

% Paths
base_path = '/home/acatalano/Desktop/HeroesData';
rs_path   = fullfile(base_path, 'RestingState');
addpath '/home/acatalano/Matlab/fieldtrip-20250106';
ft_defaults;

load(fullfile(rs_path, 'grandavg_eo2.mat')); % EO2
load(fullfile(rs_path, 'ROI.mat'));
load(fullfile(rs_path, 'grandavg_eo1.mat')); % EO1
load(fullfile(base_path, 'Elastici/TE1_durations_matrix.mat')); 
load(fullfile(base_path, 'Elastici/TE2_durations_matrix.mat'));   
%%
mean_TE1 = mean(durations_matrix_TE1, 1, 'omitnan');
mean_TE2 = mean(durations_matrix_TE2, 1, 'omitnan');

time_reduction = mean_TE1 - mean_TE2;   % TE1 − TE2
time_reduction = time_reduction(:);     % column vector

bands = {'Theta','Alpha','Beta','Gamma'};
freq_ranges = [4 8; 8 14; 15 25; 25 35];
nBands = numel(bands);

%%
% Average across channels → subjects × frequencies
freq = grandavg_cond1.freq;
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

EEG_delta = EO2_band - EO1_band;  % subjects × bands

%% ROI of cluster based
% load(fullfile(rs_path, 'ClusterStats.mat'));
% roi = struct;
% 
% for b = 1:nBands
% 
%     bandName = bands{b};
%     roi.(bandName) = struct;
%     clusterCounter = 1;
% 
%     % ---- NEGATIVE ----
%     if isfield(Clusterstatistic.(bandName),'negclusterslabelmat') && ~isempty(Clusterstatistic.(bandName).negclusterslabelmat)
% 
%         negMat = Clusterstatistic.(bandName).negclusterslabelmat;
%         negIDs = unique(negMat(:));
%         negIDs(negIDs==0) = [];
% 
%         for c = 1:length(negIDs)
%             id = negIDs(c);
% 
%             chans = find(any(negMat==id,2));
% 
%             fieldname = sprintf('cluster%d',clusterCounter);
%             roi.(bandName).(fieldname) = chans;
%             clusterCounter = clusterCounter + 1;
%         end
%     end
%     if isfield(Clusterstatistic.(bandName),'posclusterslabelmat') && ~isempty(Clusterstatistic.(bandName).posclusterslabelmat)
% 
%         posMat = Clusterstatistic.(bandName).posclusterslabelmat;
%         posIDs = unique(posMat(:));
%         posIDs(posIDs==0) = [];
% 
%         for c = 1:length(posIDs)
%             id = posIDs(c);
%             chans = find(any(posMat==id,2));
% 
%             fieldname = sprintf('cluster%d',clusterCounter);
%             roi.(bandName).(fieldname) = chans;
%             clusterCounter = clusterCounter + 1;
%         end
%     end
% end
%%
fprintf('\nCorrelation: Time reduction vs Resting-state EEG change\n');
Results_notROIspecific = struct;
for b = 1:nBands

    bandName = bands{b};

    x = time_reduction;
    y = EEG_delta(:,b);

    valid = ~isnan(x) & ~isnan(y);

    [r,p] = corr(x(valid), y(valid), 'Type','Pearson');

    Results_notROIspecific.(bandName).r = r;
    Results_notROIspecific.(bandName).p = p;
    Results_notROIspecific.(bandName).n = sum(valid);

    fprintf('%s band: r = %.3f, p = %.4f (n=%d)\n',bandName, r, p, sum(valid));

    figure;
    scatter(x(valid), y(valid),60,'filled');
    lsline;

    xlabel('Time reduction (TE1 − TE2) [s]');
    ylabel('Δ Resting Power (EO2 − EO1)');

    title(sprintf('%s band: r = %.2f, p = %.3f',bandName, r, p));

    grid on;
end
% Correlation: Time reduction vs Resting-state EEG change
% Theta band: r = 0.154, p = 0.5688 (n=16)
% Alpha band: r = -0.507, p = 0.0453 (n=16) !!
% Beta band: r = -0.203, p = 0.4507 (n=16)
% Gamma band: r = -0.339, p = 0.1996 (n=16)
% We find significant correlations between behavioral improvementin alpha
% and resting-state EEG power changes at the whole-scalp level. Alpha band is the only effect worth discussing
% With n = 17:
%%
Results = struct;

for b = 1:nBands
    
    bandName = bands{b};
    clusterNames = fieldnames(roi.(bandName));
    
    % frequency window for this band
    fmin = freq_ranges(b,1);
    fmax = freq_ranges(b,2);

    fs = find(freq >= fmin, 1, 'first');
    fe = find(freq <= fmax, 1, 'last');
    
    for c = 1:numel(clusterNames)
        
        clName = clusterNames{c};
        chan_idx = roi.(bandName).(clName);

        % ---- Extract power ----
        EO1_pow = nanmean(grandavg_cond1.powspctrm(:,chan_idx,fs:fe), [2 3]);
        EO2_pow = nanmean(grandavg_cond2.powspctrm(:,chan_idx,fs:fe), [2 3]);

        y = EO2_pow - EO1_pow;

        valid = ~isnan(x) & ~isnan(y);

        if sum(valid) >= 5
            
            [r,p] = corr(x(valid), y(valid), 'Type','Spearman');

            Results.(bandName).(clName).r = r;
            Results.(bandName).(clName).p = p;

            fprintf('%s %s: r = %.3f, p = %.4f (n=%d)\n', bandName, clName, r, p, sum(valid));

            % ---- Plot ----
            figure;
            scatter(x(valid), y(valid), 70, 'filled');
            lsline;
            xlabel('Time reduction (TE1 − TE2)');
            ylabel(sprintf('Δ Resting Power (%s %s)', bandName, clName));
            title(sprintf('%s %s: r = %.2f, p = %.3f', bandName, clName, r, p));
            grid on;
        end
    end
    
    fprintf('Done band: %s\n', bandName);
end
% Alpha cluster1: r = -0.406, p = 0.1200 (n=16)
% Done band: Alpha
% Beta cluster1: r = 0.179, p = 0.5050 (n=16)
% Beta cluster2: r = 0.053, p = 0.8479 (n=16)
% Beta cluster3: r = -0.271, p = 0.3097 (n=16)
% Done band: Beta
% Gamma cluster1: r = -0.150, p = 0.5786 (n=16)
% Done band: Gamma