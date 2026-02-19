function [onsetTime, onsetIdx] = mocap_detectOnset( ...
        speed, timeVec, threshold, searchStart, searchEnd, minSustain)
% MOCAP_DETECTONSET  Find first sample where speed exceeds threshold for
%   minSustain consecutive samples, within [searchStart : searchEnd].
%
%   Returns NaN/NaN if no onset is found in the window.
    onsetTime = NaN;
    onsetIdx  = NaN;
    n = min(searchEnd, length(speed));
    for t = searchStart : n - minSustain
        if all(speed(t : t+minSustain-1) > threshold)
            onsetTime = timeVec(t);
            onsetIdx  = t;
            return;
        end
    end
end