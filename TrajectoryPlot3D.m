% Directory where your repetition files are stored
folderPath = '/home/acatalano/Desktop/HeroesData/LV05/MocapData/Level1';

% List all repetition files
fileList = dir(fullfile(folderPath, 'motiondata_Rep*.txt'));

% Loop through each file
for k = 1:length(fileList)
    filePath = fullfile(folderPath, fileList(k).name);
    fprintf('Processing %s\n', fileList(k).name);

    % === Read position data (well-formatted rows) ===
    data = readtable(filePath, 'Delimiter', ',', 'Format', 'auto');

    % Extract positions
    R_X = data.Position_R_X; R_Y = data.Position_R_Y; R_Z = data.Position_R_Z;
    L_X = data.Position_L_X; L_Y = data.Position_L_Y; L_Z = data.Position_L_Z;
    Thimb_R_X = data.PosThimb_R_X; Thimb_R_Y = data.PosThimb_R_Y; Thimb_R_Z = data.PosThimb_R_Z;
    Thimb_L_X = data.PosThimb_L_X; Thimb_L_Y = data.PosThimb_L_Y; Thimb_L_Z = data.PosThimb_L_Z;
    Time = data.CumulativeTimeDifferenceInSeconds;

    % === Read raw lines to extract events ===
    rawLines = readlines(filePath);
    eventList = struct('time', {}, 'label', {});
    for i = 2:length(rawLines)
        line = strtrim(rawLines(i));
        parts = strsplit(line, ',');
        if length(parts) == 15 && ~isempty(strtrim(parts{end})) % last column contains event label
            eventList(end+1).time = str2double(parts{2});
            eventList(end).label = strtrim(parts{end});
        end
    end

    % === Plotting ===
    figure('Name', fileList(k).name, 'NumberTitle', 'off');
    hold on; grid on; axis equal;

    % Plot motion paths
    plot3(R_X, R_Y, R_Z, 'r-', 'LineWidth', 0.5, 'DisplayName', 'Right Hand');
    plot3(L_X, L_Y, L_Z, 'b-', 'LineWidth', 0.5, 'DisplayName', 'Left Hand');
    %plot3(Thimb_R_X, Thimb_R_Y, Thimb_R_Z, 'r-', 'LineWidth', 0.8, 'DisplayName', 'Right Thumb');
    %plot3(Thimb_L_X, Thimb_L_Y, Thimb_L_Z, 'b-', 'LineWidth', 0.8, 'DisplayName', 'Left Thumb');

    % Add event markers
    for i = 1:length(eventList)
        [~, idx] = min(abs(Time - eventList(i).time));
        posR = [Thimb_R_X(idx), Thimb_R_Y(idx), Thimb_R_Z(idx)];
        posL = [Thimb_L_X(idx), Thimb_L_Y(idx), Thimb_L_Z(idx)];
        label = eventList(i).label;
    
        switch label
            case 'GRASP_RIGHT'
                % Filled red dot
                plot3(posR(1), posR(2), posR(3), 'o', ...
                    'MarkerSize', 8, 'MarkerEdgeColor', 'r', ...
                    'MarkerFaceColor', 'r', ...
                    'DisplayName', label);
    
            case 'GRASP_LEFT'
                % Filled pink dot
                plot3(posL(1), posL(2), posL(3), 'o', ...
                    'MarkerSize', 8, 'MarkerEdgeColor', [1 0.4 0.7], ...
                    'MarkerFaceColor', [1 0.4 0.7], ...
                    'DisplayName', label);
    
            case 'RELEASE_RIGHT'
                % Hollow red dot
                plot3(posR(1), posR(2), posR(3), 'o', ...
                    'MarkerSize', 8, 'MarkerEdgeColor', 'r', ...
                    'MarkerFaceColor', 'none', ...
                    'DisplayName', label);
    
            case 'RELEASE_LEFT'
                % Hollow pink dot
                plot3(posL(1), posL(2), posL(3), 'o', ...
                    'MarkerSize', 8, 'MarkerEdgeColor', [1 0.4 0.7], ...
                    'MarkerFaceColor', 'none', ...
                    'DisplayName', label);
    
            case 'TUBE_FREEZE_Tube'
                % Red star
                plot3(posR(1), posR(2), posR(3), 'r*', 'MarkerSize', 10, 'DisplayName', label);
            case 'TUBE_FREEZE_TubeLeft'
                % Red star
                plot3(posL(1), posL(2), posL(3), 'y*', 'MarkerSize', 10, 'DisplayName', label);
            case 'TUBE_FREE_Tube'
                % Red star
                plot3(posR(1), posR(2), posR(3), 'g*', 'MarkerSize', 10, 'DisplayName', label);
            case 'TUBE_FREE_TubeLeft'
               % Red star
               plot3(posL(1), posL(2), posL(3), 'go', 'MarkerSize', 10, 'DisplayName', label);
            
           
            otherwise
                % Unknown events
                plot3(pos(1), pos(2), pos(3), '*', 'MarkerSize', 8, ...
                    'Color', 'y', 'DisplayName', label);
        end
    end

    xlabel('X Position');
    ylabel('Y Position');
    zlabel('Z Position');
    title(['3D Motion & Events - ', fileList(k).name], 'Interpreter', 'none');
    %legend('Location', 'bestoutside');
    view(3);
    hold off;
end
