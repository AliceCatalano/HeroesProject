clear; clc; close all;
 
load('/home/acatalano/Desktop/HeroesData/Elastici/PathlengthMatrix_subjXrep.mat');

%calcolo limiti per togliere outliers
valid_pl = PathLengthMatrix(:);
valid_pl = valid_pl(~isnan(valid_pl));

mean_pl = mean(valid_pl);
std_pl  = std(valid_pl);

upper_lim = mean_pl + 3*std_pl;
lower_lim = mean_pl - 3*std_pl;

% tolgo outliers 
outlier_idx_S1_A1 = (PathLengthMatrix(:,1:2) > upper_lim) | (PathLengthMatrix(:,1:2) < lower_lim);
outlier_idx_S5_A1 = (PathLengthMatrix(:,9:10) > upper_lim) | (PathLengthMatrix(:,9:10) < lower_lim);

outlier_idx_S1_A2 = (PathLengthMatrix(:,11:12) > upper_lim) | (PathLengthMatrix(:,11:12) < lower_lim);
outlier_idx_S5_A2 = (PathLengthMatrix(:,19:20) > upper_lim) | (PathLengthMatrix(:,19:20) < lower_lim);

S1_A1 = PathLengthMatrix(:,1:2);
S5_A1 = PathLengthMatrix(:,9:10);
S1_A2 = PathLengthMatrix(:,11:12);
S5_A2 = PathLengthMatrix(:,19:20);
% se tolgo pre, tolgo corrispondente post e viceversa
exclude_S1 = any(S1_A1 > upper_lim | S1_A1 < lower_lim | S1_A2 > upper_lim | S1_A2 < lower_lim, 2);
exclude_S5 = any(S5_A1 > upper_lim | S5_A1 < lower_lim | S5_A2 > upper_lim | S5_A2 < lower_lim, 2);

S1_A1(exclude_S1, :) = NaN;
S1_A2(exclude_S1, :) = NaN;

S5_A1(exclude_S5, :) = NaN;
S5_A2(exclude_S5, :) = NaN;
n_subj=17;

%%
for s = 1:n_subj
         
        S1_A1_R_means(s) = mean(S1_A1(s,1), 'omitnan');
        S1_A2_R_means(s) = mean(S1_A2(s,1), 'omitnan');
        S1_A1_L_means(s) = mean(S1_A1(s,2), 'omitnan');
        S1_A2_L_means(s) = mean(S1_A2(s,2), 'omitnan');
        
        S5_A1_R_means(s) = mean(S5_A1(s,1), 'omitnan');
        S5_A2_R_means(s) = mean(S5_A2(s,1), 'omitnan');
        S5_A1_L_means(s) = mean(S5_A1(s,2), 'omitnan');
        S5_A2_L_means(s) = mean(S5_A2(s,2), 'omitnan');
        
        
end
h_s1_a1_r = lillietest(S1_A1_R_means) ;  % not normal
h_s1_a2_r = lillietest(S1_A2_R_means) ;
h_s1_a1_l = lillietest(S1_A1_L_means) ;  % not normal
h_s1_a2_l = lillietest(S1_A2_L_means) ;

h_s5_a1_r = lillietest(S5_A1_R_means) ;  % not normal
h_s5_a2_r = lillietest(S5_A2_R_means) ;  % not normal
h_s5_a1_l = lillietest(S5_A1_L_means) ;
h_s5_a2_l = lillietest(S5_A2_L_means) ;
%%
[p_S1_R,~] = signrank(S1_A1_R_means, S1_A2_R_means); % p0.49
[p_S5_R,~] = signrank(S5_A1_R_means, S5_A2_R_means); % 0.013

[p_S1_L,~] = signrank(S1_A1_L_means, S1_A2_L_means); % p 0.19
[p_S5_L,~] = signrank(S5_A1_L_means, S5_A2_L_means); % p0.0019
%% Linear mixed-effects model CONFIGURATION, ALREADY SAVED
PL        = [];
Subject   = [];
Acq       = {};
Hand      = {};
Shape     = [];

for s = 1:17
    for sh = 1:5
        % column indices
        col_A1_R = (sh-1)*2 + 1;
        col_A1_L = (sh-1)*2 + 2;
        col_A2_R = 10 + (sh-1)*2 + 1;
        col_A2_L = 10 + (sh-1)*2 + 2;

        % ===== Acq1 =====
        PL      = [PL; PathLengthMatrix(s,col_A1_R)];
        Subject = [Subject; s];
        Acq     = [Acq; {'Pre'}];
        Hand    = [Hand; {'R'}];
        Shape   = [Shape; sh];

        PL      = [PL; PathLengthMatrix(s,col_A1_L)];
        Subject = [Subject; s];
        Acq     = [Acq; {'Pre'}];
        Hand    = [Hand; {'L'}];
        Shape   = [Shape; sh];

        % ===== Acq2 =====
        PL      = [PL; PathLengthMatrix(s,col_A2_R)];
        Subject = [Subject; s];
        Acq     = [Acq; {'Post'}];
        Hand    = [Hand; {'R'}];
        Shape   = [Shape; sh];

        PL      = [PL; PathLengthMatrix(s,col_A2_L)];
        Subject = [Subject; s];
        Acq     = [Acq; {'Post'}];
        Hand    = [Hand; {'L'}];
        Shape   = [Shape; sh];
    end
end

% Build table
tbl = table(  PL,  categorical(Subject), categorical(Acq),  categorical(Hand),  categorical(Shape), 'VariableNames', {'PathLength','Subject','Acquisition','Hand','Shape'});
%save('/home/acatalano/Desktop/HeroesData/Elastici/TE_PathLength.mat','tbl');

%% Remove NaNs (after outlier rejection)
load('/home/acatalano/Desktop/HeroesData/Elastici/TE_PathLength.mat');
tbl = tbl(~isnan(tbl.PathLength), :);
lme = fitlme(tbl,'PathLength ~ Acquisition * Hand * Shape + (1|Subject)');
anova(lme)  %ANOVA marginal tests” for fitlme are Wald F-tests on fixed effects,

%{'Acquisition' } F =3.9875  DF1 = 1  DF2 = 320 p = 0.046685   There is a global change in path length from Acq1 to Acq2, main training / intervention effect.
%{'Shape'}        F =4.0404  DF1 = 4  DF2 = 320 p = 0.0032765  Shape affects absolute path length, but not learning

%% Pre vs Post, averaged across Hand and Shape, with paired subjects

nSubjects = 17;

Pre_mean  = NaN(nSubjects,1);
Post_mean = NaN(nSubjects,1);

for s = 1:nSubjects
    % Acq1 = columns 1:10, Acq2 = columns 11:20
    Pre_vals  = PathLengthMatrix(s, 1:10);
    Post_vals = PathLengthMatrix(s, 11:20);

    Pre_mean(s)  = mean(Pre_vals,  'omitnan');
    Post_mean(s) = mean(Post_vals, 'omitnan');
end

figure; hold on;

data_plot = [Pre_mean, Post_mean];

% Boxplot
boxplot(data_plot,'Labels', {'Pre','Post'}, 'Colors','k','Symbol','');

% Individual subject lines
for s = 1:nSubjects
    if ~any(isnan(data_plot(s,:)))
        plot([1 2], data_plot(s,:), ...
            'o', ...
            'Color',[0.6 0.6 0.6], ...
            'MarkerFaceColor',[0.6 0.6 0.6]);
    end
end

ylabel('Path length [mm]');
set(gca,'LineWidth',1.5,'FontSize',14);
box off;
y_max = max(data_plot(:)) * 1.05;
bar_h = y_max * 0.02;

plot([1 2], [y_max y_max], 'k','LineWidth',1.5);
plot([1 1], [y_max-bar_h y_max], 'k','LineWidth',1.5);
plot([2 2], [y_max-bar_h y_max], 'k','LineWidth',1.5);

text(1.5, y_max + bar_h, '*','HorizontalAlignment','center','FontSize',20);

% Mean across subjects, hand, acquisition
Shape_mean = NaN(5,1);

for sh = 1:5
    cols = [ (sh-1)*2 + (1:2), 10 + (sh-1)*2 + (1:2) ];
    Shape_mean(sh) = mean(PathLengthMatrix(:,cols),'all','omitnan');
end

figure;
bar(1:5, Shape_mean);
xlabel('Shape');
ylabel('Path length [mm]');
set(gca,'LineWidth',1.5,'FontSize',14);
box off;

%%
% Configuration
baseFolderPath = '/home/acatalano/Desktop/HeroesData';
subjects = {'LV04','LV05','LV06','LV07','LV08','LV09','LV10','LV11','LV12','LV13','LV14','LV15','LV16','LV17','LV18','LV19','LV20'};%,'LV04','LV06','LV09', LV16 strange skip in the tim detection bec paused during trial, lv5rep1 skip anyway
%'LV01'  Doesn't have the elastics
max_trials = 2;
numTrialsPerLevel = 1;
numLevels = 5;
nSubjects = numel(subjects);

for j = 1:nSubjects
    subject = subjects{j};
    subject_mocap_path = fullfile(baseFolderPath, subject, 'MocapData');
    trial_counter = 0;
    for lvl = 1:numLevels
        for acq = 1:max_trials   % Acq1 / Acq2
            
            fileName = sprintf('Shape%dAcq%d.txt', lvl, acq);
            filePath = fullfile(subject_mocap_path, fileName);
    
            if ~isfile(filePath)
                fprintf('Skipping missing file: %s\n', filePath);
                continue;
            end
    
            trial_counter = trial_counter + 1;
            fprintf('Processing %s, subj %s \n', fileName, subject);
            
            % === Read position data === 
            data_R = readtable(filePath, 'Delimiter', ',', 'Format', 'auto'); 
            
            % Extract positions rightH_Pos_X,rightH_Pos_Y,rightH_Pos_Z leftH_Pos_X,leftH_Pos_Y,leftH_Pos_Z,
            Thimb_R_X = data_R.rightH_Pos_X; 
            Thimb_R_Y = data_R.rightH_Pos_Y; 
            Thimb_R_Z = data_R.rightH_Pos_Z; 
            Thimb_L_X = data_R.leftH_Pos_X; 
            Thimb_L_Y = data_R.leftH_Pos_Y; 
            Thimb_L_Z = data_R.leftH_Pos_Z; 
            Time = data_R.CumulativeTime; 
            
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
            
            Thimb_R_X_filt = Thimb_R_X_filt * 1000;
            Thimb_R_Y_filt = Thimb_R_Y_filt * 1000;
            Thimb_R_Z_filt = Thimb_R_Z_filt * 1000;
            
            Thimb_L_X_filt = Thimb_L_X_filt * 1000;
            Thimb_L_Y_filt = Thimb_L_Y_filt * 1000;
            Thimb_L_Z_filt = Thimb_L_Z_filt * 1000;
            % ===== Path length calculation (3D arc length) =====
            % Build Nx3 coordinate matrices (already in mm)
            coords_R = [Thimb_R_X_filt, Thimb_R_Y_filt, Thimb_R_Z_filt];
            coords_L = [Thimb_L_X_filt, Thimb_L_Y_filt, Thimb_L_Z_filt];
            
            % Path length (mm)
            pathLength_R = getPathLength(coords_R);   % not 50 mm/frame threshold
            pathLength_L = getPathLength(coords_L);
            
            % Column indexing
            baseCol = (acq - 1) * numLevels * 2 + (lvl - 1) * 2;
            col_R = baseCol + 1;
            col_L = baseCol + 2;
            
            PathLengthMatrix(j, col_R) = pathLength_R;
            PathLengthMatrix(j, col_L) = pathLength_L;

            % % --- Right hand ---
            % dxR = diff(Thimb_R_X_filt);
            % dyR = diff(Thimb_R_Y_filt);
            % dzR = diff(Thimb_R_Z_filt);
            % % Remove jumps above a threshold (e.g., 50 mm per frame)
            % 
            % pathLength_R = nansum(sqrt(dxR.^2 + dyR.^2 + dzR.^2));
            % outlier =  pathLength_R(pathLength_R > 50);
            % % --- Left hand ---
            % dxL = diff(Thimb_L_X_filt);
            % dyL = diff(Thimb_L_Y_filt);
            % dzL = diff(Thimb_L_Z_filt);
            % pathLength_L = nansum(sqrt(dxL.^2 + dyL.^2 + dzL.^2));
            % outlierL =  pathLength_L(pathLength_L > 50);
            % baseCol = (acq - 1) * numLevels * 2 + (lvl - 1) * 2;
            % 
            % col_R = baseCol + 1;
            % col_L = baseCol + 2;
            % 
            % PathLengthMatrix(j, col_R) = pathLength_R;
            % PathLengthMatrix(j, col_L) = pathLength_L;
            
            
            % === Save filtered trajectories === 
            %[~, baseName, ~] = fileparts(fileList(k).name);
            % savePath = fullfile(subject_mocap_path, [fileName '.mat']);
            % save(savePath, ...
            %     'Thimb_R_X_filt', 'Thimb_R_Y_filt', 'Thimb_R_Z_filt', ...
            %     'Thimb_L_X_filt', 'Thimb_L_Y_filt', 'Thimb_L_Z_filt', ...
            %     'Time', 'fs', 'fc');
            % fprintf('Saved filtered data to %s\n', savePath);
            
            % === Plotting === 
            % figure('Name', fileName, 'NumberTitle', 'off'); hold on; 
            % grid on; axis equal; 
            % xlabel('X Position'); ylabel('Y Position'); zlabel('Z Position'); 
            % title(['3D Motion (Filtered) - ', fileName, subject], 'Interpreter', 'none'); 
            % 
            % % Original (green, Left) 
            % plot3(Thimb_L_X_filt, Thimb_L_Y_filt, Thimb_L_Z_filt, 'Color', [0.5 1 0.5], 'LineWidth', 0.5, 'DisplayName', 'Left (Filtered)'); 
            % 
            % % Filtered (red Right) 
            % plot3(Thimb_R_X_filt, Thimb_R_Y_filt, Thimb_R_Z_filt, 'r-', 'LineWidth', 1.2, 'DisplayName', 'Right (Filtered)'); 
             
        end
    end
end

% 1  → Shape1Acq1_R
% 2  → Shape1Acq1_L
% 3  → Shape2Acq1_R
% 4  → Shape2Acq1_L
% ...
% 9  → Shape5Acq1_R
% 10 → Shape5Acq1_L

% 11 → Shape1Acq2_R
% 12 → Shape1Acq2_L
% ...
% 19 → Shape5Acq2_R
% 20 → Shape5Acq2_L
%% Plotting -Paired scatter plots (within-subject change)
% confronto tra prima e ultima shape di ogni soggetto e la pathlength delle due mani.
x_R= PathLengthMatrix(:,1);   % Shape1Acq1_R
y_R = PathLengthMatrix(:,9);   % Shape5Acq1_R
x_R2= PathLengthMatrix(:,11);   % Shape1Acq2_R
y_R2 = PathLengthMatrix(:,19);   % Shape5Acq2_R

x_L= PathLengthMatrix(:,2);   % Shape1Acq1_L
y_L = PathLengthMatrix(:,10);   % Shape5Acq1_L
x_L2= PathLengthMatrix(:,12);   % Shape1Acq1_L
y_L2 = PathLengthMatrix(:,10);   % Shape5Acq1_L

figure
subplot(2,2,1)
scatter(x_R, y_R, 'filled'); hold on
plot([min(x_R) max(y_R)], [min(x_R) max(y_R)], 'k--')
xlabel('Shape 1'); ylabel('Shape 5')
ylim([0 6000]);
title('Within-subject change (R, Acq1)')
grid on
subplot(2,2,2)
scatter(x_L, y_L, 'filled'); hold on
plot([min(x_L) max(y_L)], [min(x_L) max(y_L)], 'k--')
xlabel('Shape 1'); ylabel('Shape 5')
ylim([0 6000]);
title('Within-subject change (L, Acq1)'); grid on
subplot(2,2,3)
scatter(x_R2, y_R2, 'filled'); hold on
plot([min(x_R2) max(y_R2)], [min(x_R2) max(y_R2)], 'k--')
xlabel('Shape 1'); ylabel('Shape 5')
ylim([0 6000]);
title('Within-subject change (R, Acq2)'); grid on
subplot(2,2,4)
scatter(x_L2, y_L2, 'filled'); hold on
plot([min(x_L2) max(y_L2)], [min(x_L2) max(y_L2)], 'k--')
xlabel('Shape 1'); ylabel('Shape 5')
ylim([0 6000]);
title('Within-subject change (L, Acq2)'); grid on

%% subject-wise trajectories
figure; 
subplot(2,2,1); hold on
for s = 1:nSubjects
    y = PathLengthMatrix(s, 1:2:9);  % Shape1–5, Acq1, Right hand
    plot(1:5, y, '-o', 'LineWidth', 1)
end
xlabel('Shape'); ylabel('Path Length (mm)'); 
xticks([1 2 3 4 5]);
title('Right hand – Acquisition 1 (within-subject trajectories)')
subplot(2,2,3); hold on
for s = 1:nSubjects
    y = PathLengthMatrix(s, 2:2:10);  % Shape1–5, Acq1, Left hand
    plot(1:5, y, '-o', 'LineWidth', 1)
end
xlabel('Shape'); ylabel('Path Length (mm)'); xticks([1 2 3 4 5]);
title('Left hand – Acquisition 1 (within-subject trajectories)')

subplot(2,2,2); hold on
for s = 1:nSubjects
    y = PathLengthMatrix(s, 11:2:19);  % Shape1–5, Acq2, Right hand
    plot(1:5, y, '-o', 'LineWidth', 1)
end
xlabel('Shape'); ylabel('Path Length (mm)'); 
xticks([1 2 3 4 5]);
title('Right hand – Acquisition 2 (within-subject trajectories)')
subplot(2,2,4); hold on
for s = 1:nSubjects
    y = PathLengthMatrix(s, 12:2:20);  % Shape1–5, Acq1, Left hand
    plot(1:5, y, '-o', 'LineWidth', 1)
end
xlabel('Shape'); ylabel('Path Length (mm)'); xticks([1 2 3 4 5]);
title('Left hand – Acquisition 2 (within-subject trajectories)')

%% Difference plots

diff_S5_S1_R = PathLengthMatrix(:,9) - PathLengthMatrix(:,1);
diff_S5_S1_L = PathLengthMatrix(:,10) - PathLengthMatrix(:,2);
diff_S5_S2_R = PathLengthMatrix(:,19) - PathLengthMatrix(:,11);
diff_S5_S2_L = PathLengthMatrix(:,20) - PathLengthMatrix(:,12);


figure;
subplot(2,2,1);
histogram(diff_S5_S1_R, 'BinMethod','fd')
xlabel('Δ Path Length (Shape5 − Shape1, mm)')
ylabel('Count')
xlim([-3000 6000]);ylim([0 8]);
title('Distribution of within-subject differences');
subplot(2,2,2)
histogram(diff_S5_S1_L, 'BinMethod','fd')
xlabel('Δ Path Length (Shape5 − Shape1, mm)')
ylabel('Count')
xlim([-3000 6000]);ylim([0 8]);
title('Distribution of within-subject differences')

subplot(2,2,3);
histogram(diff_S5_S2_R, 'BinMethod','fd')
xlabel('Δ Path Length (Shape5 − Shape1, mm)')
ylabel('Count')
xlim([-3000 6000]);ylim([0 8]);
title('Distribution of within-subject differences Rep2');
subplot(2,2,4)
histogram(diff_S5_S2_L, 'BinMethod','fd')
xlabel('Δ Path Length (Shape5 − Shape1, mm)')
ylabel('Count')
xlim([-3000 6000]);ylim([0 8]);
title('Distribution of within-subject differences Rep2')

%% Box + individual points
data_R = PathLengthMatrix(:,1:2:9);  % Shapes 1–5
data_L = PathLengthMatrix(:,2:2:10);

data_R2 = PathLengthMatrix(:,11:2:19);  % Shapes 1–5
data_L2 = PathLengthMatrix(:,12:2:20);
figure;

% -------- Right hand – Acq1 --------
subplot(2,2,1); hold on
violinplot(data_R);
plot(data_R','k.','MarkerSize',10)
xlabel('Shape'); ylabel('Path Length (mm)')
title('Right hand – Acq1');

% -------- Left hand – Acq1 --------
subplot(2,2,2); hold on
violinplot(data_L);
plot(data_L','k.','MarkerSize',10)
xlabel('Shape'); ylabel('Path Length (mm)')
title('Left hand – Acq1');

% -------- Right hand – Acq2 --------
subplot(2,2,3); hold on
violinplot(data_R2);
plot(data_R2','k.','MarkerSize',10)
xlabel('Shape'); ylabel('Path Length (mm)')
title('Right hand – Acq2');

% -------- Left hand – Acq2 --------
subplot(2,2,4); hold on
violinplot(data_L2);
plot(data_L2','k.','MarkerSize',10)
xlabel('Shape'); ylabel('Path Length (mm)')
title('Left hand – Acq2');

%% Log-scale diagnostic plot
figure;
subplot(2,2,1);
boxchart(log10(PathLengthMatrix(:,1:2:9)))
ylabel('log10(Path Length)')
xlabel('Shape')
title('Log-scaled path length (L, Acq1)')
subplot(2,2,2);
boxchart(log10(PathLengthMatrix(:,2:2:10)))
ylabel('log10(Path Length)')
xlabel('Shape')
title('Log-scaled path length (L, Acq1)')

subplot(2,2,3);
boxchart(log10(PathLengthMatrix(:,11:2:19)))
ylabel('log10(Path Length)')
xlabel('Shape')
title('Log-scaled path length (L, Acq2)')
subplot(2,2,4);
boxchart(log10(PathLengthMatrix(:,12:2:20)))
ylabel('log10(Path Length)')
xlabel('Shape')
title('Log-scaled path length (L, Acq2)')

%% Hand comparison
R = PathLengthMatrix(:,1); % Shape1Acq1_R
L = PathLengthMatrix(:,2); % Shape1Acq1_L

figure
scatter(R, L, 'filled'); hold on
plot([min(R) max(R)], [min(R) max(R)], 'k--')
xlabel('Right'); ylabel('Left')
title('Hand comparison (Shape1, Acq1)')
axis equal