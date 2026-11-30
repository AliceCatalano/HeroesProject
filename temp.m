basePath = '/home/acatalano/Desktop/HeroesData';
subject  = 'LV18';

mocapFile = fullfile(basePath, subject, 'MocapData', 'Shape1Acq1.txt');
data      = readtable(mocapFile);

% Time vector
timeVec = data.CumulativeTime;

% Positions
R = [data.rightH_Pos_X, data.rightH_Pos_Y, data.rightH_Pos_Z];
L = [data.leftH_Pos_X,  data.leftH_Pos_Y,  data.leftH_Pos_Z];

% Speed
dt = diff(timeVec);
dt(dt <= 0) = median(dt(dt > 0));
speed_R = [0; vecnorm(diff(R), 2, 2) ./ dt];
speed_L = [0; vecnorm(diff(L), 2, 2) ./ dt];

% Parameters (same as in your script)
ts_offset    = 2.818;
BASELINE_SEC = 0.5;
MAX_SEARCH_SEC = 10;
SPEED_NSIGMA   = 4;
MIN_SUSTAIN    = 3;

% Windows
baseStart = find(timeVec >= ts_offset - BASELINE_SEC, 1);
baseEnd   = find(timeVec >= ts_offset, 1);
searchEnd = find(timeVec <= ts_offset + MAX_SEARCH_SEC, 1, 'last');

if isempty(baseStart), baseStart = 1; end
if isempty(baseEnd),   baseEnd = baseStart + 1; end
if isempty(searchEnd), searchEnd = length(timeVec); end

% Thresholds
thr_R = mean(speed_R(baseStart:baseEnd)) + ...
        SPEED_NSIGMA * std(speed_R(baseStart:baseEnd));
thr_L = mean(speed_L(baseStart:baseEnd)) + ...
        SPEED_NSIGMA * std(speed_L(baseStart:baseEnd));

fprintf('Threshold R: %.4f\n', thr_R);
fprintf('Threshold L: %.4f\n', thr_L);
fprintf('Max speed R in search window: %.4f\n', ...
        max(speed_R(baseEnd:searchEnd)));
fprintf('Max speed L in search window: %.4f\n', ...
        max(speed_L(baseEnd:searchEnd)));

% Plot
figure('Name', 'LV18 Shape1 Acq1 - Diagnosis');

subplot(2,1,1)
plot(timeVec, speed_R, 'r'); hold on;
plot(timeVec, speed_L, 'b');
yline(thr_R, 'r--', 'Thr R');
yline(thr_L, 'b--', 'Thr L');
xline(ts_offset, 'k', 'Ts');
xline(ts_offset + MAX_SEARCH_SEC, 'k--', 'Search end');
xlabel('Time (s)'); ylabel('Speed (m/s)');
title('Full speed profile');
legend('Right', 'Left');
grid on;

subplot(2,1,2)
% Zoom into the search window
t_start_idx = max(1, baseStart - 20);
t_end_idx   = min(length(timeVec), searchEnd + 20);
plot(timeVec(t_start_idx:t_end_idx), ...
     speed_R(t_start_idx:t_end_idx), 'r'); hold on;
plot(timeVec(t_start_idx:t_end_idx), ...
     speed_L(t_start_idx:t_end_idx), 'b');
yline(thr_R, 'r--');
yline(thr_L, 'b--');
xline(ts_offset, 'k', 'Ts');
xline(ts_offset + MAX_SEARCH_SEC, 'k--', 'Search end');
xlabel('Time (s)'); ylabel('Speed (m/s)');
title('Zoomed: search window');
legend('Right', 'Left');
grid on;