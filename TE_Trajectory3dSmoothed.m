clear; clc; close all;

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
            fprintf('Processing %s\n', fileName);
            
            % === Read position data === 
            data = readtable(filePath, 'Delimiter', ',', 'Format', 'auto'); 
            
            % Extract positions rightH_Pos_X,rightH_Pos_Y,rightH_Pos_Z leftH_Pos_X,leftH_Pos_Y,leftH_Pos_Z,
            Thimb_R_X = data.rightH_Pos_X; 
            Thimb_R_Y = data.rightH_Pos_Y; 
            Thimb_R_Z = data.rightH_Pos_Z; 
            Thimb_L_X = data.leftH_Pos_X; 
            Thimb_L_Y = data.leftH_Pos_Y; 
            Thimb_L_Z = data.leftH_Pos_Z; 
            Time = data.CumulativeTime; 
            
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

            % --- Right hand ---
            dxR = diff(Thimb_R_X_filt);
            dyR = diff(Thimb_R_Y_filt);
            dzR = diff(Thimb_R_Z_filt);
            % Remove jumps above a threshold (e.g., 50 mm per frame)
            
            pathLength_R = nansum(sqrt(dxR.^2 + dyR.^2 + dzR.^2));
            outlier =  pathLength_R(pathLength_R > 50);
            % --- Left hand ---
            dxL = diff(Thimb_L_X_filt);
            dyL = diff(Thimb_L_Y_filt);
            dzL = diff(Thimb_L_Z_filt);
            pathLength_L = nansum(sqrt(dxL.^2 + dyL.^2 + dzL.^2));
            outlierL =  pathLength_L(pathLength_L > 50);
            baseCol = (acq - 1) * numLevels * 2 + (lvl - 1) * 2;

            col_R = baseCol + 1;
            col_L = baseCol + 2;
            
            PathLengthMatrix(j, col_R) = pathLength_R;
            PathLengthMatrix(j, col_L) = pathLength_L;
            
            % === Read raw lines to extract events === % 
            rawLines = readlines(filePath); 
            % eventList = struct('time', {}, 'label', {}); 
            % for i = 2:length(rawLines) 
                % line = strtrim(rawLines(i)); 
                % parts = strsplit(line, ','); 
                % if length(parts) == 15 && ~isempty(strtrim(parts{end})) 
                    % eventList(end+1).time = str2double(parts{2}); 
                    % eventList(end).label = strtrim(parts{end}); 
                % end 
            % end 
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