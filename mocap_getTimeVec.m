function timeVec = mocap_getTimeVec(data, defaultHz)
% MOCAP_GETTIMEVEC  Extract cumulative time vector from a MoCap table.
%   Handles training files ('CumulativeTimeDifferenceInSeconds') and
%   test files ('CumulativeTime'). Falls back to a uniform grid at
%   defaultHz if neither column is found.
    if any(strcmp(data.Properties.VariableNames, 'CumulativeTimeDifferenceInSeconds'))
        timeVec = data.CumulativeTimeDifferenceInSeconds;
    elseif any(strcmp(data.Properties.VariableNames, 'CumulativeTime'))
        timeVec = data.CumulativeTime;
    else
        timeVec = (0:height(data)-1)' / defaultHz;
    end
end