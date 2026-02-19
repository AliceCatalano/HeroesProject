function corrected = mocap_correctionDialog(timeVec, R, L, fig3d)
% MOCAP_CORRECTIONDIALOG  Dialog to manually correct a movement onset by
%   entering a 3D coordinate read from the rotatable plot.
%   Snaps to the nearest actual sample on the trajectory.
%
%   Returns struct with fields:
%     .R_time, .R_idx  — NaN if right hand was not corrected
%     .L_time, .L_idx  — NaN if left hand was not corrected

    corrected.R_time = NaN;  corrected.R_idx = NaN;
    corrected.L_time = NaN;  corrected.L_idx = NaN;

    answer = inputdlg( ...
        {'Corrected RIGHT hand [x y z]  (leave blank = keep auto):', ...
         'Corrected LEFT  hand [x y z]  (leave blank = keep auto):'}, ...
        'Manual onset correction — read coordinate from 3D plot', ...
        [1 75]);

    if isempty(answer)
        fprintf('  Correction cancelled.\n');
        return;
    end

    figure(fig3d);
    hold on;

    % Right hand
    if ~isempty(strtrim(answer{1}))
        newR = str2num(answer{1}); %#ok<ST2NM>
        if numel(newR) == 3
            [~, idx] = min(vecnorm(R - newR, 2, 2));
            corrected.R_time = timeVec(idx);
            corrected.R_idx  = idx;
            fprintf('  → Right corrected: sample %d  →  %.3f s after Ts\n', ...
                idx, timeVec(idx));
            plot3(R(idx,1), R(idx,2), R(idx,3), ...
                'rp', 'MarkerFaceColor', 'r', 'MarkerSize', 14, ...
                'DisplayName', sprintf('R corrected (%.3fs)', timeVec(idx)));
            text(R(idx,1), R(idx,2), R(idx,3), ...
                sprintf('  R corr: %.3fs', timeVec(idx)), ...
                'Color', 'r', 'FontSize', 10, 'FontWeight', 'bold');
        else
            warning('Right: expected 3 numbers, got %d. Ignored.', numel(newR));
        end
    end

    % Left hand
    if ~isempty(strtrim(answer{2}))
        newL = str2num(answer{2}); %#ok<ST2NM>
        if numel(newL) == 3
            [~, idx] = min(vecnorm(L - newL, 2, 2));
            corrected.L_time = timeVec(idx);
            corrected.L_idx  = idx;
            fprintf('  → Left corrected: sample %d  →  %.3f s after Ts\n', ...
                idx, timeVec(idx));
            plot3(L(idx,1), L(idx,2), L(idx,3), ...
                'bp', 'MarkerFaceColor', 'b', 'MarkerSize', 14, ...
                'DisplayName', sprintf('L corrected (%.3fs)', timeVec(idx)));
            text(L(idx,1), L(idx,2), L(idx,3), ...
                sprintf('  L corr: %.3fs', timeVec(idx)), ...
                'Color', 'b', 'FontSize', 10, 'FontWeight', 'bold');
        else
            warning('Left: expected 3 numbers, got %d. Ignored.', numel(newL));
        end
    end

    drawnow;
end