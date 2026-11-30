function metrics = mocap_getBimanualCoordination(R, L, timeVec)
%GETBIMANUALCOORDINATION  Classic bimanual-coordination kinematic metrics
%   for a single trial's two-hand trajectories.
%
%   metrics = getBimanualCoordination(R, L, timeVec)
%
%   Inputs
%     R, L    - [N x 3] filtered right/left hand position trajectories,
%               same trial, same sampling (e.g. Thimb_R_*_filt /
%               Thimb_L_*_filt from Training_Trajectory3dSmoothed.m)
%     timeVec - [N x 1] time vector (seconds); used only to estimate fs
%
%   Output: struct with fields
%     ASD              - Average Separation Distance between the two tool
%                         tips (same units as R/L). Correlates with
%                         bimanual coordination skill in surgical tasks
%                         (Exploring hand coordination as a measure of
%                         surgical skill, ScienceDirect S0022480416301597).
%     SpeedCorrelation - Pearson correlation between right/left speed
%                         profiles (temporal coupling of the two hands).
%     HandLag_sec      - Time lag (s) at which cross-correlation of the
%                         two speed profiles peaks. Positive = left hand
%                         lags right hand.
%     PeakXCorr        - Cross-correlation value at that lag.
%
%   This is a whole-trial summary: one row per (Subject, Shape, Repetition)
%   in the master trial table, not a per-timepoint series.

    n = min([size(R,1), size(L,1), numel(timeVec)]);
    R = R(1:n,:); L = L(1:n,:); timeVec = timeVec(1:n);

    validRows = all(~isnan(R),2) & all(~isnan(L),2) & ~isnan(timeVec);
    R = R(validRows,:); L = L(validRows,:); timeVec = timeVec(validRows);

    if size(R,1) < 5
        metrics = struct('ASD', NaN, 'SpeedCorrelation', NaN, ...
                          'HandLag_sec', NaN, 'PeakXCorr', NaN);
        return;
    end

    % --- Average Separation Distance ---
    sep = vecnorm(R - L, 2, 2);
    metrics.ASD = mean(sep, 'omitnan');

    % --- Speed profiles ---
    dt = diff(timeVec);
    dt(dt <= 0) = median(dt(dt > 0));
    speedR = [0; vecnorm(diff(R), 2, 2) ./ dt];
    speedL = [0; vecnorm(diff(L), 2, 2) ./ dt];
    fs = 1 / median(dt);

    % --- Temporal coupling ---
    if std(speedR) > 0 && std(speedL) > 0
        metrics.SpeedCorrelation = corr(speedR, speedL, 'rows', 'complete');
    else
        metrics.SpeedCorrelation = NaN;
    end

    % --- Lag at peak cross-correlation (search +/- 1 s) ---
    maxLagSamp = min(round(1.0 * fs), floor(numel(speedR)/2));
    if maxLagSamp >= 1
        [xc, lags] = xcorr(speedL - mean(speedL), speedR - mean(speedR), maxLagSamp, 'coeff');
        [peakVal, peakPos] = max(xc);
        metrics.HandLag_sec = lags(peakPos) / fs;
        metrics.PeakXCorr   = peakVal;
    else
        metrics.HandLag_sec = NaN;
        metrics.PeakXCorr   = NaN;
    end
end
