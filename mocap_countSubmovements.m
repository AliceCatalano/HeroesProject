function [nSubmovements, peakIdx, peakVals] = mocap_countSubmovements(velMag, fs, minPeakProminenceFrac, minPeakDistanceSec)
%COUNTSUBMOVEMENTS  Count discrete velocity peaks (submovements) in a speed profile.
%
% Classic motor-learning / surgical-skill economy-of-movement metric: novices decompose a movement into many small corrective submovements,
%   experts produce fewer, larger ones. Counted here as local maxima of the speed profile that are prominent and separated enough in time not
%   to be sampling noise (Balasubramanian et al. 2012; submovement composition literature, e.g. PMC3489904).
%
%   Inputs
%     velMag                 - [N x 1] speed (velocity magnitude) profile
%     fs                     - sampling rate (Hz)
%     minPeakProminenceFrac  - min peak prominence as a fraction of the
%                              trial's own peak speed (default 0.05)
%     minPeakDistanceSec     - min time between counted peaks, seconds
%                              (default 0.15 s)
%
%   Outputs
%     nSubmovements - scalar count of submovements (NaN if too little data)
%     peakIdx       - sample indices of detected peaks
%     peakVals      - speed values at detected peaks
%
%   Requires Signal Processing Toolbox (findpeaks) - already a dependency
%   of this repo (butter/filtfilt are used in Training_Trajectory3dSmoothed.m).

    if nargin < 3 || isempty(minPeakProminenceFrac), minPeakProminenceFrac = 0.05; end
    if nargin < 4 || isempty(minPeakDistanceSec),     minPeakDistanceSec     = 0.15; end

    velMag = velMag(:);
    velMag = velMag(~isnan(velMag));

    if numel(velMag) < 3 || max(velMag) == 0
        nSubmovements = NaN; peakIdx = []; peakVals = [];
        return;
    end

    minProm     = minPeakProminenceFrac * max(velMag);
    minDistSamp = max(1, round(minPeakDistanceSec * fs));

    [peakVals, peakIdx] = findpeaks(velMag, ...
        'MinPeakProminence', minProm, ...
        'MinPeakDistance',   minDistSamp);

    nSubmovements = numel(peakIdx);
end
