function rpe = mocap_getRelativePathEfficiency(pathLengths, referenceMethod)
%GETRELATIVEPATHEFFICIENCY  Calibration-free substitute for Index of
%   Curvature: ratio of each trial's path length to an empirical "best
%   achievable" reference path length, instead of a physically measured
%   ideal (peg-to-peg) path length.
%
%   Use this when getShapeTemplate.m cannot be calibrated (no measured peg
%   coordinates available, board no longer accessible, etc.) - it needs
%   nothing beyond the path lengths you already compute elsewhere in this
%   repo (getPathLength.m / TrainingPathLength.mat).
%
%   rpe = getRelativePathEfficiency(pathLengths, referenceMethod)
%
%   Inputs
%     pathLengths     - [n x 1] vector of path lengths to normalize. Pool
%                        every trial for one (Shape, Hand) across the
%                        WHOLE cohort (all subjects, all repetitions) so
%                        the reference is an actually-observed "best
%                        performance", not just one subject's own best -
%                        which would just re-derive the CV metric you
%                        already compute in Training_LearningCurves.m.
%     referenceMethod - 'cohort_min' (default): reference = the single
%                        shortest path length observed anywhere in
%                        pathLengths (empirical "best achievable" proxy
%                        for the ideal path).
%                       'cohort_p10': reference = 10th percentile of
%                        pathLengths - more robust to one freak short
%                        trial or tracking glitch than the strict minimum.
%
%   Output
%     rpe - [n x 1] pathLengths ./ reference. 1.0 = matched the empirical
%           best observed in the cohort; >1 = proportionally more
%           distance traveled than the most efficient observed trial.
%
%   INTERPRETATION CAVEAT: this is NOT the same claim as a true
%   peg-calibrated Index of Curvature ("how close to the geometrically
%   optimal shape"), because the empirical best trial may itself be
%   somewhat inefficient. It answers a related but different question -
%   "how far is this trial from the best anyone in this cohort has been
%   observed to do on this shape" - which is enough to serve the same
%   role as a spatial-efficiency covariate alongside Duration and SAL in
%   the LME, without requiring pegboard calibration.

    if nargin < 2 || isempty(referenceMethod), referenceMethod = 'cohort_min'; end

    pathLengths = pathLengths(:);
    valid = pathLengths(~isnan(pathLengths) & pathLengths > 0);

    if isempty(valid)
        rpe = NaN(size(pathLengths));
        return;
    end

    switch referenceMethod
        case 'cohort_min'
            refLength = min(valid);
        case 'cohort_p10'
            refLength = prctile(valid, 10);
        otherwise
            error('getRelativePathEfficiency:unknownMethod', ...
                'Unknown referenceMethod "%s"', referenceMethod);
    end

    rpe = pathLengths / refLength;
end
