% Training_ComplexMotorMetrics.m
%
%  Computes the "classic motor-learning applied to a complex task" metrics
%  identified in the literature review that are NOT already produced by
%  Training_Trajectory3dSmoothed.m (PathLength) or
%  Training_MovementSmoothness.m (Spectral Arc Length):
%
%    - Number of submovements (velocity-peak count; economy of movement)
%    - Bimanual coordination: Average Separation Distance, speed
%      correlation, hand lag
%    - Index of Curvature (actual/ideal path length) IF shape templates
%      have been calibrated in getShapeTemplate.m (otherwise NaN - see
%      that file's header)
%
%  Input: the *_filt.mat files produced by Part 1 of
%  Training_Trajectory3dSmoothed.m (Thimb_R/L_X/Y/Z_filt + Time), i.e. run
%  that script's filtering loop (with the save block uncommented) first.
%
%  Output: tblComplexMetrics, one row per (Subject, Shape, Repetition),
%  saved to ComplexMotorMetrics.mat next to TrainingPathLength.mat.
clear; clc; close all;

baseFolderPath = '/home/acatalano/Desktop/HeroesData';
subjects = {'LV01','LV05','LV07','LV08','LV10','LV11','LV12','LV13','LV14','LV15','LV16','LV17','LV18','LV19','LV20'};
shapeNames = {'line','triangle','square','pentagon','hourglass'}; % Level1..Level5

numLevels = 5;
numReps   = 10;

Subject        = [];
Shape          = [];
Rep            = [];
NumSubmov_R    = [];
NumSubmov_L    = [];
ASD            = [];
SpeedCorr      = [];
HandLag_sec    = [];
PathLength_R   = [];
PathLength_L   = [];

fprintf('\n===== COMPLEX MOTOR METRICS (submovements, bimanual, path efficiency) =====\n');

for j = 1:numel(subjects)
    subject = subjects{j};
    fprintf('>>> %s\n', subject);

    for lvl = 1:numLevels
        level_path = fullfile(baseFolderPath, subject, 'MocapData', sprintf('Level%d', lvl));
        matFiles = dir(fullfile(level_path, 'motiondata_Rep*.mat'));


        for k = 1:numel(matFiles)
            try
                S = load(fullfile(level_path, matFiles(k).name), ...
                    'Thimb_R_X_filt','Thimb_R_Y_filt','Thimb_R_Z_filt', ...
                    'Thimb_L_X_filt','Thimb_L_Y_filt','Thimb_L_Z_filt', 'Time');

                coords_R = [S.Thimb_R_X_filt, S.Thimb_R_Y_filt, S.Thimb_R_Z_filt] * 1000; % mm
                coords_L = [S.Thimb_L_X_filt, S.Thimb_L_Y_filt, S.Thimb_L_Z_filt] * 1000; % mm
                timeVec  = S.Time;

                dt = diff(timeVec); dt(dt <= 0) = median(dt(dt > 0), 'omitnan');
                fs = 1 / median(dt, 'omitnan');
                if isnan(fs) || fs <= 0, fs = 100; end

                velMagR = [0; vecnorm(diff(coords_R), 2, 2) ./ dt];
                velMagL = [0; vecnorm(diff(coords_L), 2, 2) ./ dt];

                % --- Number of submovements ---
                nSubR = mocap_countSubmovements(velMagR, fs);
                nSubL = mocap_countSubmovements(velMagL, fs);

                % --- Bimanual coordination ---
                bimanual = mocap_getBimanualCoordination(coords_R, coords_L, timeVec);

                % --- Path length (needed as input to Relative Path Efficiency, computed cohort-wide after this loop) ---
                plR = getPathLength(coords_R);
                plL = getPathLength(coords_L);


                Subject(end+1,1)       = j;        %#ok<AGROW>
                Shape(end+1,1)         = lvl;       %#ok<AGROW>
                Rep(end+1,1)           = k;         %#ok<AGROW>
                NumSubmov_R(end+1,1)   = nSubR;      %#ok<AGROW>
                NumSubmov_L(end+1,1)   = nSubL;      %#ok<AGROW>
                ASD(end+1,1)           = bimanual.ASD;             %#ok<AGROW>
                SpeedCorr(end+1,1)     = bimanual.SpeedCorrelation; %#ok<AGROW>
                HandLag_sec(end+1,1)   = bimanual.HandLag_sec;      %#ok<AGROW>
                PathLength_R(end+1,1)  = plR;       %#ok<AGROW>
                PathLength_L(end+1,1)  = plL;       %#ok<AGROW>
            catch ME
                fprintf('    [ERROR] %s L%d Rep%d: %s\n', subject, lvl, k, ME.message);
                continue;
            end
        end
    end
end

tblComplexMetrics = table(categorical(Subject), categorical(Shape), Rep, ...
    NumSubmov_R, NumSubmov_L, ASD, SpeedCorr, HandLag_sec,PathLength_R, PathLength_L, ...
    'VariableNames', {'Subject','Shape','Repetition','NumSubmovements_R','NumSubmovements_L', ...
        'ASD','SpeedCorrelation','HandLag_sec','PathLength_R', 'PathLength_L'});
% --- Relative Path Efficiency: pool ALL subjects x repetitions within each Shape, separately per hand, so the reference is the best path
%     length actually observed in the cohort for that shape (see mocap_getRelativePathEfficiency.m for why this needs to be cohort-wide,
%     not per-subject). ---
tblComplexMetrics.RelPathEfficiency_R = NaN(height(tblComplexMetrics), 1);
tblComplexMetrics.RelPathEfficiency_L = NaN(height(tblComplexMetrics), 1);

for lvl = 1:numLevels
    idx = tblComplexMetrics.Shape == categorical(lvl);
    tblComplexMetrics.RelPathEfficiency_R(idx) = mocap_getRelativePathEfficiency(tblComplexMetrics.PathLength_R(idx));
    tblComplexMetrics.RelPathEfficiency_L(idx) = mocap_getRelativePathEfficiency(tblComplexMetrics.PathLength_L(idx));
end


save(fullfile(baseFolderPath, 'Training', 'ComplexMotorMetrics.mat'), 'tblComplexMetrics');
fprintf('\nSaved: %s\n', fullfile(baseFolderPath, 'Training', 'ComplexMotorMetrics.mat'));

%% Quick sanity plots (mirrors Training_MovementSmoothness.m style)
figure('Position', [100 100 900 500]);
meanSubmov = grpstats(tblComplexMetrics.NumSubmovements_R, tblComplexMetrics.Shape, 'mean');
bar(1:numLevels, meanSubmov, 'FaceColor', [0.3 0.6 0.9]);
xticklabels(shapeNames); xlabel('Shape'); ylabel('Mean # Submovements (R hand)');
title('Submovement count by shape'); grid on;

figure('Position', [100 100 900 500]);
hold on;
for lvl = 1:numLevels
    idx = tblComplexMetrics.Shape == categorical(lvl);
    m = grpstats(tblComplexMetrics.ASD(idx), tblComplexMetrics.Repetition(idx), 'mean');
    plot(1:numReps, m, '-o', 'LineWidth', 2);
end
xlabel('Repetition'); ylabel('ASD (mm)');
legend(shapeNames); title('Bimanual Average Separation Distance across training'); grid on;

figure('Position', [100 100 900 500]);
hold on;
for lvl = 1:numLevels
    idx = tblComplexMetrics.Shape == categorical(lvl);
    m = grpstats(tblComplexMetrics.RelPathEfficiency_R(idx), tblComplexMetrics.Repetition(idx), 'mean');
    plot(1:numReps, m, '-o', 'LineWidth', 2);
end
xlabel('Repetition'); ylabel('Relative Path Efficiency (R hand, 1 = cohort best)');
legend(shapeNames); title('Path efficiency relative to cohort-best trial, across training'); grid on;