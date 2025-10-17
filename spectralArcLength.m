function sal = spectralArcLength(vel, fs)
    % Computes Spectral Arc Length smoothness metric
    % Reference: Balasubramanian et al., PLoS ONE 2012
    % Input: vel should be a 1D vector of velocity magnitudes
    % Output: sal - scalar smoothness value
    
    % Ensure column vector
    vel = vel(:);
    
    % Remove NaN values
    vel = vel(~isnan(vel));
    
    % Check minimum data requirement
    if length(vel) < 2
        sal = 0;
        return;
    end
    
    % Zero-mean velocity
    vel = vel - mean(vel);
    
    N = length(vel);
    
    % Compute FFT
    f = (0:N-1)' * (fs/N);
    V = abs(fft(vel));
    
    % Take positive frequencies only
    V = V(1:floor(N/2));
    f = f(1:floor(N/2));
    
    % Handle edge cases
    if isempty(V) || max(f) == 0 || max(V) == 0
        sal = 0;
        return;
    end
    
    % Normalize frequency and amplitude
    f_norm = f / max(f);
    V_norm = V / max(V);
    
    % Log transform for arc-length
    logV = log(V_norm + eps);
    
    % Compute arc length in frequency domain
    df = diff(f_norm);
    dV = diff(logV);
    
    % Return scalar value
    sal = -sum(sqrt(df.^2 + dV.^2));
end
