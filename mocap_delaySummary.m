function mocap_delaySummary(trialResults, subject, phase, labelCol1, labelCol2)
% MOCAP_DELAYSUMMARY  Bar chart of Ts-to-MvOn delay per trial.
%
%   trialResults - table with columns MvOn_delay_sec, DetectionFailed,
%                  and the two ID columns named by labelCol1 / labelCol2
%   labelCol1/2  - e.g. 'Level','Rep'  or  'Shape','Acq'

    nT     = height(trialResults);
    delays = trialResults.MvOn_delay_sec;
    failed = trialResults.DetectionFailed;
    ok     = ~failed & ~isnan(delays);

    figure('Color', 'w', 'Name', ...
        sprintf('[%s] %s — Ts→MvOn delays', subject, phase));
    hold on;

    maxY = max([delays(ok); 0.5]);

    if any(ok)
        bar(find(ok), delays(ok), 0.6, ...
            'FaceColor', [0.27 0.55 0.83], 'EdgeColor', 'none');
    end
    if any(failed)
        bar(find(failed), repmat(maxY * 0.5, sum(failed), 1), 0.6, ...
            'FaceColor', [0.9 0.3 0.3], 'EdgeColor', 'none');
        text(find(failed), repmat(maxY * 0.55, sum(failed), 1), ...
            repmat({'FAIL'}, sum(failed), 1), ...
            'HorizontalAlignment', 'center', 'FontSize', 7, ...
            'Color', [0.6 0 0]);
    end
    if any(ok)
        yline(mean(delays(ok)), '--k', ...
            sprintf('Mean = %.3f s', mean(delays(ok))), ...
            'LabelHorizontalAlignment', 'left', 'FontSize', 9);
    end

    col1 = trialResults.(labelCol1);
    col2 = trialResults.(labelCol2);
    lbls = arrayfun(@(a,b) sprintf('%s%d / %s%d', labelCol1, a, labelCol2, b), ...
        col1, col2, 'UniformOutput', false);
    xticks(1:nT);
    xticklabels(lbls);
    xtickangle(45);

    xlabel('Trial');
    ylabel('Ts → MvOn delay (s)');
    title(sprintf('[%s] %s — Movement onset delay after Ts', subject, phase), ...
        'FontSize', 13);
    legend({'Detected', 'Failed'}, 'Location', 'northeastoutside');
    grid on; box off;
    hold off;

    if any(ok)
        fprintf('\n[%s] %s delay stats:\n', subject, phase);
        fprintf('  Mean=%.3f  SD=%.3f  Min=%.3f  Max=%.3f s\n', ...
            mean(delays(ok)), std(delays(ok)), min(delays(ok)), max(delays(ok)));
    end
end