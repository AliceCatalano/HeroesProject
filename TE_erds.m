clear, close all
restoredefaultpath;
addpath '/home/acatalano/Documents/MATLAB/fieldtrip-20250106';
ft_defaults;
addpath '/home/acatalano/Matlab/eeglab_current/eeglab2026.0.0';
eeglab;
subjects = {'LV01','LV05','LV07','LV08','LV10','LV11','LV12','LV13','LV14','LV15','LV16','LV17','LV18','LV19','LV20'};

base_path = '/home/acatalano/Desktop/HeroesData/Elastici';
images_path = '/home/acatalano/Desktop/HeroesData';

bands = {'Theta', 'Alpha', 'Beta', 'Gamma'};
freq_ranges = [4 8; 8 14; 15 25; 25 35];
load('/home/acatalano/Desktop/HeroesData/Elastici/TE2_ERD_Matrix.mat');

time= -2:0.05:2;
freq =2:0.5:40;
timeERDS=find(time<=-0.4, 1, 'last');
timeERDE=find(time<=0.2, 1, 'last');
    
timeERSS=find(time<=0.21, 1, 'last');
timeERSE=find(time<=1, 1, 'last');
ERD_values = nan(16, 5);
ERS_values = nan(16, 5);
bs = find(freq == 15);
be = find(freq == 25);
for i = 16
   for j = 1:5
        [ERD, indERD] = min(nanmean(nanmean(TE2_ERD_Matrix(i, j, :, bs:be, timeERDS:timeERDE), 3), 4));
        [ERS, indERS] = max(nanmean(nanmean(TE2_ERD_Matrix(i, j, :, bs:be, timeERSS:timeERSE), 3), 4));
        sampleERD = timeERDS + indERD;
        sampleERS = timeERSS + indERS;
        
        % Store ERD and ERS values
        ERD_values(i, j) = ERD;
        ERS_values(i, j) = ERS;
        modulation_values(i, j) = ERS - ERD;
        % subplot(10, 5, j);
        % plot(squeeze(nanmean(nanmean(nanmean(nanmean(Training_allSbjMatrix(i, j, :, bs:be, :), 3), 2), 4), 1)))
        % hold on
        % plot(sampleERD, ERD, 'o')
        % plot(sampleERS, ERS, '*')
        % title(['Trial', num2str(j)])
    end
end

% Calculate mean and std for ERD and ERS for each trial across subjects
mean_ERD = nanmean(ERD_values, 1);
std_ERD = nanstd(ERD_values, 0, 1);
mean_ERS = nanmean(ERS_values, 1);
std_ERS = nanstd(ERS_values, 0, 1);

% Plot mean and std for ERD and ERS for each trial
b=figure;
set(gcf, 'Units', 'normalized', 'OuterPosition', [0 0 1 1]);

errorbar(1:5, mean_ERD, std_ERD, 'o-');
hold on;
errorbar(1:5, mean_ERS, std_ERS, '*-');
title('Mean and STD of ERS for each trial');
xlabel('Trial');
ylabel('ERS Value');

figure;
errorbar(1:5, mean(modulation_values, 'omitnan'),std(modulation_values, 'omitnan'))

