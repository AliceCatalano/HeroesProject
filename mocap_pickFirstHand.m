function [onsetTime, whichHand] = mocap_pickFirstHand(onsetTime_R, onsetTime_L)
% MOCAP_PICKFIRSTHAND  Return the earlier of the two hand onset times.
%   If only one is detected, that hand is returned.
%   Returns NaN / "None" if neither hand has an onset.
    if ~isnan(onsetTime_R) && ~isnan(onsetTime_L)
        if onsetTime_R <= onsetTime_L
            onsetTime = onsetTime_R;  whichHand = "Right";
        else
            onsetTime = onsetTime_L;  whichHand = "Left";
        end
    elseif ~isnan(onsetTime_R)
        onsetTime = onsetTime_R;  whichHand = "Right";
    elseif ~isnan(onsetTime_L)
        onsetTime = onsetTime_L;  whichHand = "Left";
    else
        onsetTime = NaN;           whichHand = "None";
    end
end