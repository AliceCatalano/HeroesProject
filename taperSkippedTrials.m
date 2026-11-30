function TFRhann = taperSkippedTrials(TFRhann, subject)

    % Define skipped repetitions
    switch subject
        case 'LV01'
            skipped = [];
        case 'LV05'
            skipped = [12 13 15 16 26 35 41 42 43 47];
        case 'LV07'
            skipped = [2 3 5 10 11 13 14 16 17 19 20 21 23 32 35 39 41 43 49 50];
        case 'LV08'
            skipped = [12 15 16 17 26 29 36 42 45];
        case 'LV10'
            skipped = [1 4 6 9 11 12 17 22 23 26 27 31 32 33 34 35 37 38 39 40 43 44 45 47 50];
        case 'LV11'
            skipped = [2 3 16 27 29 35 36 39 41 45 49];
        case 'LV12'
            skipped = [5 12 16 18 19 25 29 36 37 42 43 46 48];
        case 'LV13'
            skipped = [2 7 8 9 12 14 15 16 19 21 27 28 29 32 34 36 37 38 39 41 42 43 44];
        case 'LV14'
            skipped = [1 2 3 5 8 15 21 29 31 36 41 43 44 45 46 49];
        case 'LV15'
            skipped = [1 2 6 8 10 12 15 16 17 21 22 24 27 28 29 30 31 32 33 34 35 37 38 39 42 43 44 45 46];
        case 'LV16'
            skipped = [1 11 14 25 26 28 29 30 31 32 33 36 38 40 41 42 43 44 45 50];
        case 'LV17'
            skipped = [1 11 12 13 20 21 25 27 28 29 31 32 37 38 40 41 44 46 49 50];
        case 'LV18'
            skipped = [1 2 6 11 18 25 31 34 38 39 41 44 45];
        case 'LV19'
            skipped = [1 5 12 17 24 29 31 33 34 36 37 38 39 40 41 44];
        case 'LV20'
            skipped = [1 2 10 12 13 19 22 29 30 32 35 36 37 38 39 41 44 49];
        otherwise
            skipped = [];
    end
    
    % Desired number of repetitions
    nTrials = 50;
    currentTrials = size(TFRhann.powspctrm, 1);
    
    % Pad powspctrm with NaNs up to nTrials
    if currentTrials < nTrials
        tmp = nan(nTrials, size(TFRhann.powspctrm,2), size(TFRhann.powspctrm,3), size(TFRhann.powspctrm,4));
        tmp(1:currentTrials, :, :, :) = TFRhann.powspctrm;
        TFRhann.powspctrm = tmp;
    end
    
    % Pad trialinfo with missing rows up to nTrials
    if isfield(TFRhann, 'trialinfo')
        oldTrialinfo = TFRhann.trialinfo;
        if currentTrials < nTrials
            emptyRows = oldTrialinfo(ones(nTrials - currentTrials, 1), :);
            % replace values with missing, matching each column's type
            for c = 1:width(emptyRows)
                if isnumeric(emptyRows.(c))
                    emptyRows.(c) = NaN(height(emptyRows), 1);
                elseif iscell(emptyRows.(c))
                    emptyRows.(c) = repmat({''}, height(emptyRows), 1);
                end
            end
            TFRhann.trialinfo = [oldTrialinfo; emptyRows];
        end
    end
    
    % Pad sampleinfo with NaNs up to nTrials
    if isfield(TFRhann, 'sampleinfo')
        tmp = nan(nTrials, 2);
        tmp(1:currentTrials, :) = TFRhann.sampleinfo;
        TFRhann.sampleinfo = tmp;
    end
    % Pad cumtapcnt with NaNs up to nTrials (rows = trials, cols = freq)
    if isfield(TFRhann, 'cumtapcnt')
        nCols = size(TFRhann.cumtapcnt, 2);
        tmp = nan(nTrials, nCols);
        tmp(1:currentTrials, :) = TFRhann.cumtapcnt;
        TFRhann.cumtapcnt = tmp;
    end
    
    % Insert a NaN row at each skipped-trial position, shifting the rest down
    % (single pass, mirrors the logic in taperRange.m)
    for idx = skipped
        if idx <= size(TFRhann.powspctrm, 1)
            TFRhann.powspctrm(idx+1:end, :, :, :) = TFRhann.powspctrm(idx:end-1, :, :, :);
            TFRhann.powspctrm(idx, :, :, :) = NaN;
        end
    
        if isfield(TFRhann, 'trialinfo') && idx <= height(TFRhann.trialinfo)
            TFRhann.trialinfo(idx+1:end, :) = TFRhann.trialinfo(idx:end-1, :);
            for c = 1:width(TFRhann.trialinfo)
                if isnumeric(TFRhann.trialinfo.(c))
                    TFRhann.trialinfo{idx, c} = NaN;
                elseif iscell(TFRhann.trialinfo.(c))
                    TFRhann.trialinfo{idx, c} = {''};
                end
            end
        end
    
        if isfield(TFRhann, 'sampleinfo') && idx <= size(TFRhann.sampleinfo, 1)
            TFRhann.sampleinfo(idx+1:end, :) = TFRhann.sampleinfo(idx:end-1, :);
            TFRhann.sampleinfo(idx, :) = NaN;
        end
        if isfield(TFRhann, 'cumtapcnt') && idx <= size(TFRhann.cumtapcnt, 1)
            TFRhann.cumtapcnt(idx+1:end, :) = TFRhann.cumtapcnt(idx:end-1, :);
            TFRhann.cumtapcnt(idx, :) = NaN;
        end
    end

end