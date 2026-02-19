function fig = mocap_plot3D_withTs(R, L, timeVec, onsetIdx_R, onsetIdx_L, ...
                                     onsetTime_R, onsetTime_L, ts_offset, label)
% MOCAP_PLOT3D_WITHTS  Plot 3D hand trajectories with Ts marker and onset.
%   Same as mocap_plot3D but adds a star (*) marker at the Ts position.
%
%   Inputs:
%     R, L           - [N x 3] position matrices
%     timeVec        - [N x 1] time vector (seconds, absolute mocap time)
%     onsetIdx_R/L   - sample index of detected onset (NaN if not detected)
%     onsetTime_R/L  - onset time RELATIVE TO TS (seconds after Ts)
%     ts_offset      - mocap time when Ts fires (seconds)
%     label          - string for figure title

    fig = figure('Color', 'w', 'Name', label);
    hold on; grid on; axis equal;

    % Full trajectory
    plot3(R(:,1), R(:,2), R(:,3), 'r-', 'LineWidth', 1.5, ...
        'DisplayName', 'Right Hand');
    plot3(L(:,1), L(:,2), L(:,3), 'b-', 'LineWidth', 1.5, ...
        'DisplayName', 'Left Hand');

    % % Start-of-mocap markers (t=0)
    % plot3(R(1,1), R(1,2), R(1,3), 'r^', 'MarkerSize', 8, ...
    %     'MarkerFaceColor', [1 0.6 0.6], 'DisplayName', 'Mocap start (t=0)');
    % plot3(L(1,1), L(1,2), L(1,3), 'b^', 'MarkerSize', 8, ...
    %     'MarkerFaceColor', [0.6 0.6 1], 'DisplayName', '');

    % Ts marker (star at ts_offset)
    [~, ts_idx_R] = min(abs(timeVec - ts_offset));
    [~, ts_idx_L] = min(abs(timeVec - ts_offset));
    plot3(R(ts_idx_R,1), R(ts_idx_R,2), R(ts_idx_R,3), ...
        'rp', 'MarkerSize', 14, 'MarkerFaceColor', 'y', 'MarkerEdgeColor', 'k', ...
        'LineWidth', 1.5, 'DisplayName', sprintf('Ts (t=%.3fs)', ts_offset));
    plot3(L(ts_idx_L,1), L(ts_idx_L,2), L(ts_idx_L,3), ...
        'bp', 'MarkerSize', 14, 'MarkerFaceColor', 'y', 'MarkerEdgeColor', 'k', ...
        'LineWidth', 1.5, 'DisplayName', '');

    % Auto-detected onset markers (times are relative to Ts)
    if ~isnan(onsetIdx_R)
        plot3(R(onsetIdx_R,1), R(onsetIdx_R,2), R(onsetIdx_R,3), ...
            'ro', 'MarkerSize', 10, 'MarkerFaceColor', 'r', ...
            'DisplayName', sprintf('R onset (+%.3fs after Ts)', onsetTime_R));
        text(R(onsetIdx_R,1), R(onsetIdx_R,2), R(onsetIdx_R,3), ...
            sprintf('  R: +%.3fs', onsetTime_R), 'Color', 'r', 'FontSize', 10);
    end
    if ~isnan(onsetIdx_L)
        plot3(L(onsetIdx_L,1), L(onsetIdx_L,2), L(onsetIdx_L,3), ...
            'bo', 'MarkerSize', 10, 'MarkerFaceColor', 'b', ...
            'DisplayName', sprintf('L onset (+%.3fs after Ts)', onsetTime_L));
        text(L(onsetIdx_L,1), L(onsetIdx_L,2), L(onsetIdx_L,3), ...
            sprintf('  L: +%.3fs', onsetTime_L), 'Color', 'b', 'FontSize', 10);
    end

    title(label, 'FontSize', 12, 'Interpreter', 'none');
    xlabel('X'); ylabel('Y'); zlabel('Z');
    legend('Location', 'best');
    view(45, 25);
    rotate3d(fig, 'on');   % enable mouse rotation
    hold off;
end