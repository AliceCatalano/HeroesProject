clear; clc; close all;

% Configuration
baseFolderPath = '/home/acatalano/Desktop/HeroesData';
subjects = {'LV01','LV05','LV07','LV08','LV10','LV11','LV12','LV13','LV14','LV15','LV16','LV17','LV18','LV19','LV20'};%,'LV04','LV06','LV09', LV16 strange skip in the tim detection bec paused during trial, lv5rep1 skip anyway

max_trials = 50;
numTrialsPerLevel = 10;
numLevels = 5;
nSubjects = numel(subjects);

for j = 1:nSubjects
    subject = subjects{j};
    subject_mocap_path = fullfile(baseFolderPath, subject, 'MocapData');
    trial_counter = 0;
    for lvl = 1:numLevels
        level_path = fullfile(subject_mocap_path, sprintf('Level%d', lvl));
        fileList = dir(fullfile(level_path, 'motiondata_Rep*.txt'));
        
        for k = 1:length(fileList) 
            trial_counter = trial_counter + 1;
            filePath = fullfile(level_path, fileList(k).name); 
            fprintf('Processing %s\n', fileList(k).name); 
            
            % === Read position data === 
            data = readtable(filePath, 'Delimiter', ',', 'Format', 'auto'); 
            
            % Extract positions 
            Thimb_R_X = data.PosThimb_R_X; 
            Thimb_R_Y = data.PosThimb_R_Y; 
            Thimb_R_Z = data.PosThimb_R_Z; 
            Thimb_L_X = data.PosThimb_L_X; 
            Thimb_L_Y = data.PosThimb_L_Y; 
            Thimb_L_Z = data.PosThimb_L_Z; 
            Time = data.CumulativeTimeDifferenceInSeconds; 
            
            % === Estimate sampling rate === 
            fs = 1 / mean(diff(Time), 'omitnan'); % Hz 
            fc = 5; % cutoff frequency (Hz) 
            [b,a] = butter(2, fc/(fs/2), 'low'); % 2nd-order low-pass 
            
            % === Despiking (remove tracking dropouts) === 
            win = 15; 
            thr = 3; 
            smoothX = movmedian(Thimb_R_X, win); 
            mask = abs(Thimb_R_X - smoothX) < thr * std(Thimb_R_X); 
            Thimb_R_X(~mask) = NaN; 
            Thimb_R_X = fillmissing(Thimb_R_X, 'pchip'); 
            
            smoothY = movmedian(Thimb_R_Y, win); 
            mask = abs(Thimb_R_Y - smoothY) < thr * std(Thimb_R_Y); 
            Thimb_R_Y(~mask) = NaN; 
            Thimb_R_Y = fillmissing(Thimb_R_Y, 'pchip'); 
            
            smoothZ = movmedian(Thimb_R_Z, win); 
            mask = abs(Thimb_R_Z - smoothZ) < thr * std(Thimb_R_Z); 
            Thimb_R_Z(~mask) = NaN; Thimb_R_Z = fillmissing(Thimb_R_Z, 'pchip'); 
            
            smoothLX = movmedian(Thimb_L_X, win); 
            mask = abs(Thimb_L_X - smoothLX) < thr * std(Thimb_L_X); 
            Thimb_L_X(~mask) = NaN; Thimb_L_X = fillmissing(Thimb_L_X, 'pchip'); 
            
            smoothLY = movmedian(Thimb_L_Y, win); 
            mask = abs(Thimb_L_Y - smoothLY) < thr * std(Thimb_L_Y); 
            Thimb_L_Y(~mask) = NaN; 
            Thimb_L_Y = fillmissing(Thimb_L_Y, 'pchip'); 
            
            smoothlZ = movmedian(Thimb_L_Z, win); 
            mask = abs(Thimb_L_Z - smoothlZ) < thr * std(Thimb_L_Z); 
            Thimb_L_Z(~mask) = NaN; 
            Thimb_L_Z = fillmissing(Thimb_L_Z, 'pchip'); 
            
            % === Filtering === 
            Thimb_R_X_filt = filtfilt(b, a, Thimb_R_X); 
            Thimb_R_Y_filt = filtfilt(b, a, Thimb_R_Y); 
            Thimb_R_Z_filt = filtfilt(b, a, Thimb_R_Z); 
            Thimb_L_X_filt = filtfilt(b, a, Thimb_L_X); 
            Thimb_L_Y_filt = filtfilt(b, a, Thimb_L_Y); 
            Thimb_L_Z_filt = filtfilt(b, a, Thimb_L_Z); 
            
            % === Save filtered trajectories === 
            % [~, baseName, ~] = fileparts(fileList(k).name);
            % savePath = fullfile(level_path, [baseName '.mat']);
            % save(savePath, ...
            %     'Thimb_R_X_filt', 'Thimb_R_Y_filt', 'Thimb_R_Z_filt', ...
            %     'Thimb_L_X_filt', 'Thimb_L_Y_filt', 'Thimb_L_Z_filt', ...
            %     'Time', 'fs', 'fc');
            % fprintf('Saved filtered data to %s\n', savePath);
            % 
            % === Plotting === 
            % figure('Name', fileList(k).name, 'NumberTitle', 'off'); hold on; 
            % grid off; axis equal; 
            % xlabel('X Position'); ylabel('Y Position'); zlabel('Z Position'); 
            % title(['3D Motion (Filtered) - ', fileList(k).name], 'Interpreter', 'none'); 
            % 
            % % Original (green, transparent) 
            % plot3(Thimb_L_X_filt, Thimb_L_Y_filt, Thimb_L_Z_filt, 'Color', [0.5 1 0.5], 'LineWidth', 0.5, 'DisplayName', 'Left (Filtered)'); 
            % 
            % % Filtered (red) 
            % plot3(Thimb_R_X_filt, Thimb_R_Y_filt, Thimb_R_Z_filt, 'r-', 'LineWidth', 1.2, 'DisplayName', 'Right (Filtered)'); 
            
            
            % legend('Location','bestoutside'); 
            % view(3); hold off; 
            % Convert to mm if needed
        end
    end
end

%%
clear; clc;

baseFolderPath = '/home/acatalano/Desktop/HeroesData';
subjects = {'LV01','LV05','LV07','LV08','LV10','LV11','LV12','LV13','LV14','LV15','LV16','LV17','LV18','LV19','LV20'};
numLevels = 5;
numReps   = 10;

PL        = [];
Subject   = [];
Shape     = [];
Rep       = [];
Hand      = {};

for j = 1:numel(subjects)
    subject = subjects{j};
    for lvl = 1:numLevels
        level_path = fullfile(baseFolderPath, subject, 'MocapData', sprintf('Level%d', lvl));
        matFiles = dir(fullfile(level_path, 'motiondata_Rep*.mat'));

        for k = 1:numel(matFiles)
            load(fullfile(level_path, matFiles(k).name), ...
                'Thimb_R_X_filt','Thimb_R_Y_filt','Thimb_R_Z_filt', ...
                'Thimb_L_X_filt','Thimb_L_Y_filt','Thimb_L_Z_filt');

            coords_R = [Thimb_R_X_filt, Thimb_R_Y_filt, Thimb_R_Z_filt] * 1000;
            coords_L = [Thimb_L_X_filt, Thimb_L_Y_filt, Thimb_L_Z_filt] * 1000;

            pathLength_R = getPathLength(coords_R);
            pathLength_L = getPathLength(coords_L);

            % Store
            PL(end+1,1)      = pathLength_R;
            Subject(end+1,1) = j;
            Shape(end+1,1)   = lvl;
            Rep(end+1,1)     = k;
            Hand{end+1,1}    = 'R';

            PL(end+1,1)      = pathLength_L;
            Subject(end+1,1) = j;
            Shape(end+1,1)   = lvl;
            Rep(end+1,1)     = k;
            Hand{end+1,1}    = 'L';
        end
    end
end

tblTrain = table(PL,categorical(Subject),categorical(Shape),Rep, categorical(Hand),'VariableNames', {'PathLength','Subject','Shape','Repetition','Hand'});

save('/home/acatalano/Desktop/HeroesData/TrainingPathLength.mat','tblTrain');

tblTrain = table( PL,  categorical(Subject),  categorical(Shape),  Rep, categorical(Hand),  'VariableNames', {'PathLength','Subject','Shape','Repetition','Hand'});

lme_train = fitlme(tblTrain,  'PathLength ~ Repetition * Shape * Hand + (1|Subject)');
anova(lme_train)

lme_train_rs = fitlme(tblTrain,'PathLength ~ Repetition * Shape * Hand + (Repetition|Subject)');
anova(lme_train_rs)
%% Apply ANOVA and plots
load('/home/acatalano//Desktop/HeroesData/Training/TrainingPathLength.mat')

lme_train = fitlme(tblTrain,  'PathLength ~ Repetition * Shape * Hand + (1|Subject)');
anova(lme_train)

lme_train_rs = fitlme(tblTrain,'PathLength ~ Repetition * Shape * Hand + (Repetition|Subject)');
anova(lme_train_rs)


earlyTbl = tblTrain(tblTrain.Repetition<=3,:);
lateTbl  = tblTrain(tblTrain.Repetition>=8,:);

% Average within early and late phases
earlyAvg = groupsummary(earlyTbl, {'Subject','Shape','Hand'}, 'mean', 'PathLength');
lateAvg  = groupsummary(lateTbl,  {'Subject','Shape','Hand'}, 'mean', 'PathLength');

% Align rows (critical)
earlyAvg = sortrows(earlyAvg, {'Subject','Shape','Hand'});
lateAvg  = sortrows(lateAvg,  {'Subject','Shape','Hand'});

delta = lateAvg.mean_PathLength - earlyAvg.mean_PathLength;

[p,~,stats] = signrank(earlyAvg.mean_PathLength, lateAvg.mean_PathLength);

% Learning curves (mean ± SEM)
figure; hold on
for sh = 1:5
    idx = tblTrain.Shape==categorical(sh) & tblTrain.Hand=='R';
    m = grpstats(tblTrain.PathLength(idx), tblTrain.Repetition(idx), 'mean');
    plot(1:10, m, '-o', 'LineWidth', 2)
end
xlabel('Repetition'); ylabel('Path Length (mm)');
legend('Shape1','Shape2','Shape3','Shape4','Shape5');
title('Training learning curves – Right hand');

% Spaghetti plots (individual learning)
figure; hold on
for s = 1:15
    idx = tblTrain.Subject==categorical(s) & ...
          tblTrain.Shape==categorical(3) & ...
          tblTrain.Hand=='R';
    plot(tblTrain.Repetition(idx), tblTrain.PathLength(idx), '-o')
end
xlabel('Repetition'); ylabel('Path Length');
title('Individual learning – Shape 3, Right hand');

% Early–late difference distribution
delta = late - early;

figure;
histogram(delta,'BinMethod','fd');
xlabel('Δ Path Length (Late − Early)');
ylabel('Count');
title('Training-related change');