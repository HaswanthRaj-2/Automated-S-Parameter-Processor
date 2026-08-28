% =========================================================================
% Automated S-Parameter Processor
% Target: 3-Port Square/Closed-Loop Wilkinson Power Divider
% =========================================================================
clc; clear; close all;

filename = 'wilkinson_closed_loop.s3p';

% Check if file exists to prevent hard crashes
if ~isfile(filename)
    error('File %s not found. Please place the Touchstone file in the active directory.', filename);
end

%% 1. Data Extraction Pipeline
fprintf('--- Parsing Touchstone File: %s ---\n', filename);
S_obj = sparameters(filename);
freq_Hz = S_obj.Frequencies;
freq_GHz = freq_Hz / 1e9; % Convert to GHz for plotting

% Extract complex S-matrices
% S_obj.Parameters is a 3x3xN matrix, where N is the number of frequency points
S_matrix = S_obj.Parameters;

%% 2. Vectorized Math Engine (Complex to Magnitude in dB)
% We extract the specific paths for a Wilkinson Power Divider
% Port 1: Input | Port 2: Output 1 | Port 3: Output 2

% Return Loss (S11)
S11_complex = squeeze(S_matrix(1, 1, :));
S11_dB = 20 * log10(abs(S11_complex));

% Insertion Loss (S21 and S31)
S21_complex = squeeze(S_matrix(2, 1, :));
S21_dB = 20 * log10(abs(S21_complex));

S31_complex = squeeze(S_matrix(3, 1, :));
S31_dB = 20 * log10(abs(S31_complex));

% Output Isolation (S23) - Dependent on the 100-ohm isolation resistor
S23_complex = squeeze(S_matrix(2, 3, :));
S23_dB = 20 * log10(abs(S23_complex));

%% 3. Automated Metrics Calculation
% Find the operating bandwidth where Return Loss is strictly <= -10 dB
threshold_dB = -10;
valid_indices = find(S11_dB <= threshold_dB);

if isempty(valid_indices)
    fprintf('WARNING: Design does not achieve -10 dB return loss at any frequency.\n');
else
    f_lower = freq_GHz(valid_indices(1));
    f_upper = freq_GHz(valid_indices(end));
    bandwidth = f_upper - f_lower;
    
    fprintf('Performance Metrics Automatically Extracted:\n');
    fprintf('  -> Lower -10dB Cutoff: %.3f GHz\n', f_lower);
    fprintf('  -> Upper -10dB Cutoff: %.3f GHz\n', f_upper);
    fprintf('  -> Operating Bandwidth:  %.3f GHz\n', bandwidth);
    
    % Check power balance at the center frequency
    center_idx = round(mean(valid_indices));
    fprintf('  -> S21 at Center Freq: %.2f dB\n', S21_dB(center_idx));
    fprintf('  -> S31 at Center Freq: %.2f dB\n', S31_dB(center_idx));
    fprintf('  -> Port Isolation (S23): %.2f dB\n', S23_dB(center_idx));
end

%% 4. Generate Publication-Ready Subplots
figure('Name', 'Wilkinson Power Divider S-Parameters', 'Color', 'w', 'Position', [100, 100, 900, 600]);

% Subplot 1: Return Loss & Isolation
subplot(2,1,1);
plot(freq_GHz, S11_dB, 'b-', 'LineWidth', 2); hold on;
plot(freq_GHz, S23_dB, 'r--', 'LineWidth', 2);
yline(-10, 'k:', 'LineWidth', 1.5); % -10 dB reference line
grid on;
title('Return Loss (S_{11}) and Output Isolation (S_{23})');
xlabel('Frequency (GHz)');
ylabel('Magnitude (dB)');
legend('S_{11} (Return Loss)', 'S_{23} (Isolation)', '-10 dB Threshold', 'Location', 'Best');
ylim([-40 0]);

% Subplot 2: Insertion Loss (Power Split)
subplot(2,1,2);
plot(freq_GHz, S21_dB, 'm-', 'LineWidth', 2); hold on;
plot(freq_GHz, S31_dB, 'c--', 'LineWidth', 2);
yline(-3.01, 'k:', 'LineWidth', 1.5); % Ideal 3dB split reference
grid on;
title('Insertion Loss (S_{21} and S_{31})');
xlabel('Frequency (GHz)');
ylabel('Magnitude (dB)');
legend('S_{21} (Port 2)', 'S_{31} (Port 3)', 'Ideal -3.01 dB Split', 'Location', 'Best');
ylim([-5 0]);

fprintf('--- Processing Complete. View Figure 1 for plots. ---\n');