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
            [~, baseName, ~] = fileparts(fileList(k).name);
            savePath = fullfile(level_path, [baseName '.mat']);
            save(savePath, ...
                'Thimb_R_X_filt', 'Thimb_R_Y_filt', 'Thimb_R_Z_filt', ...
                'Thimb_L_X_filt', 'Thimb_L_Y_filt', 'Thimb_L_Z_filt', ...
                'Time', 'fs', 'fc');
            fprintf('Saved filtered data to %s\n', savePath);
            
            % === Plotting === 
            figure('Name', fileList(k).name, 'NumberTitle', 'off'); hold on; 
            grid off; axis equal; 
            xlabel('X Position'); ylabel('Y Position'); zlabel('Z Position'); 
            title(['3D Motion (Filtered) - ', fileList(k).name], 'Interpreter', 'none'); 
           
            % Original (green, transparent) 
            plot3(Thimb_L_X_filt, Thimb_L_Y_filt, Thimb_L_Z_filt, 'Color', [0.5 1 0.5], 'LineWidth', 0.5, 'DisplayName', 'Left (Filtered)'); 
            
            % Filtered (red) 
            plot3(Thimb_R_X_filt, Thimb_R_Y_filt, Thimb_R_Z_filt, 'r-', 'LineWidth', 1.2, 'DisplayName', 'Right (Filtered)'); 
            
            % === Event markers (optional) === 
            % for i = 1:length(eventList) 
                % [~, idx] = min(abs(Time - eventList(i).time)); 
                % posR = [Thimb_R_X_filt(idx), Thimb_R_Y_filt(idx), Thimb_R_Z_filt(idx)]; 
                % label = eventList(i).label; 
                % switch label 
                    % case 'GRASP_RIGHT' % plot3(posR(1), posR(2), posR(3), 'ro', 'MarkerFaceColor','r', 'MarkerSize', 8); 
                    % case 'RELEASE_RIGHT' % plot3(posR(1), posR(2), posR(3), 'ro', 'MarkerFaceColor','none', 'MarkerSize', 8); 
                    % case 'TUBE_FREEZE_Tube' % plot3(posR(1), posR(2), posR(3), 'r*', 'MarkerSize', 10); 
                % end 
            % end 
            % legend('Location','bestoutside'); 
            % view(3); hold off; 
        end
    end
end