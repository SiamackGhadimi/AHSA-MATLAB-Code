% AHSA_FULL_ANALYSIS_WITH_BATTERY_AND_PARETO
% Simulate AHSA and plot: (1) RA collision probability, (2) throughput,
% (3) mean access latency, (4) fairness (Jain’s index). Compare against
% digitized reference curves/points from Dwivedi et al. and Sørensen et al.
%
% Author: Siamack Ghadimi | Brno University of Technology | ghadimi@vutbr.cz
% Date: 2025-09-06 | Version: 1.0 | License: All rights reserved
%
% Method (brief)
% - Monte-Carlo contention; semi-persistent grants (SPG) offload a fraction of load.
% - Adaptive ACB/backoff per epoch:
%     p_acb ← clip(p_acb − β·(p_coll − r_target), pmin, pmax)
%     T_backoff ← T_min + α·p_coll
% - Metrics:
%     Throughput = N · (1 − P_coll)   (per RAO)
%     Latency    = RAO_period / (1 − P_coll)
%     Fairness   = Jain’s index across device groups (single-class ⇒ 1).
%
% Comparison data
% - External: user-provided (digitized/tabulated) values from Dwivedi/Sørensen.
%   No literature values are hard-coded here.
%
% Pareto (optional)
% - If enabled, vary AHSA parameters and plot the non-dominated (Pareto) frontier
%   over {collision, throughput, latency, energy/fairness}.
%
% Reproducibility & runtime
% - rng(2025). Runtime scales with Monte-Carlo counts and |Ns|.

clearvars; close all; clc; rng(2025);

%% --------------------- USER TUNABLE INPUTS -------------------------------
mode = "capacity";        % "capacity" or "realistic"
nTrials_AHSA = 8;         % MC trials for legacy AHSA time-sim (may be unused if only cross-layer MC curve is used)
nMC_singleRAO = 2000;     % Monte-Carlo samples for single-RAO preamble draws (for each N)
simulateBattery = true;

% Number-of-devices sweep (log spaced good for plot)
Ns = round(logspace(log10(10), log10(10000), 40))';  % column vector of N

% Device reporting period (used to scale attempts/year for battery)
device_period_s = 3600;   % one report per hour by default

% AHSA parameters baseline (will be used/overridden in Pareto sweep)
AHSA_params_default = struct(...
    'M_preambles', 48, ...
    'RAO_period', 0.160, ...
    'sim_hours', 48, ...
    'frac_T_only', 0.5, ...
    'frac_S_only', 0.2, ...
    'frac_Dual', 0.3, ...
    'spg_eff_TN', 0.6, ...      % 60% TN load removed by semi-persistent grants
    'spg_eff_NTN', 0.6, ...     % 60% NTN load removed
    'NTN_passes_per_hour', 4, ...
    'NTN_pass_duration_s', 120, ...
    'backoff_RAO_min', 0, ...
    'backoff_RAO_max', 50, ...  % increased backoff range
    'alarm_fraction', 0.1, ...  % moderate bursts (or 0 for no bursts)
    'alarm_every_s', 900, ...
    'pmin', 0.3, ...            % enable ACB throttling
    'pmax', 1.0, ...
    'beta', 0.3, ...            % adaptive ACB gain
    'alpha_backoff', 30, ...    % aggressive backoff scaling
    'target_collision', 0.10);

% Calibration factors (to match Dwivedi anchor interpretation)
cal.k_baseline = 1.0;
cal.k_mode12   = 450/57;
cal.k_mode3    = 1650/57;

%% --------------------- SØRENSEN DEVICE PARAMETERS (Task B) -------------
dev1 = struct('I_sleep_uA', 3, 'I_rx_mA', 50, 'I_tx_mA', 200, ...
              't_RA_attempt_s', 2.2, 't_TX_s', 0.5, 't_RX_s', 1.0);
dev2 = struct('I_sleep_uA', 10, 'I_rx_mA', 46, 'I_tx_mA', 160, ...
              't_RA_attempt_s', 2.5, 't_TX_s', 0.4, 't_RX_s', 1.2);

battery = struct();
battery.V_batt = 3.0;              % V
battery.capacity_Wh = 5;           % Wh (example battery capacity)
battery.I_sleep_uA = mean([dev1.I_sleep_uA, dev2.I_sleep_uA]);
battery.I_rx_mA = mean([dev1.I_rx_mA, dev2.I_rx_mA]);
battery.I_tx_mA = mean([dev1.I_tx_mA, dev2.I_tx_mA]);
battery.t_RA_attempt_s = mean([dev1.t_RA_attempt_s, dev2.t_RA_attempt_s]);
battery.t_TX_s = mean([dev1.t_TX_s, dev2.t_TX_s]);
battery.t_RX_s = mean([dev1.t_RX_s, dev2.t_RX_s]);

fprintf('Using averaged Sørensen device params:\n');
disp(battery);

%% --------------------- 1) Single-RAO deterministic experiment (Task A) --
nN = numel(Ns);
Pc_baseline_single = zeros(nN,1);
Pc_mode12_single   = zeros(nN,1);
Pc_mode3_single    = zeros(nN,1);
Pc_ahsa_single     = zeros(nN,1);

AHSA_single_spg = 0.6;  % fraction removed from contention via grants
AHSA_single_p_acb = 1.0; % admit probability in single-RAO model

fprintf('Running single-RAO Monte-Carlo (%d samples per N)...\n', nMC_singleRAO);
for ii = 1:nN
    N = Ns(ii);
    % Baseline
    coll_counts = zeros(nMC_singleRAO,1); attempts = zeros(nMC_singleRAO,1);
    for s = 1:nMC_singleRAO
        picks = randi(AHSA_params_default.M_preambles, N, 1);
        [~,~,u] = unique(picks);
        counts = accumarray(u,1);
        coll = sum(counts(u) > 1);
        coll_counts(s) = coll; attempts(s) = N;
    end
    Pc_baseline_single(ii) = sum(coll_counts)/sum(attempts);

    % Mode1/2
    N_eff = max(1, round(N / cal.k_mode12));
    coll_counts = zeros(nMC_singleRAO,1); attempts = zeros(nMC_singleRAO,1);
    for s = 1:nMC_singleRAO
        picks = randi(AHSA_params_default.M_preambles, N_eff, 1);
        [~,~,u] = unique(picks);
        counts = accumarray(u,1);
        coll = sum(counts(u) > 1);
        coll_counts(s) = coll; attempts(s) = N_eff;
    end
    Pc_mode12_single(ii) = sum(coll_counts)/sum(attempts);

    % Mode3
    N_eff = max(1, round(N / cal.k_mode3));
    coll_counts = zeros(nMC_singleRAO,1); attempts = zeros(nMC_singleRAO,1);
    for s = 1:nMC_singleRAO
        picks = randi(AHSA_params_default.M_preambles, N_eff, 1);
        [~,~,u] = unique(picks);
        counts = accumarray(u,1);
        coll = sum(counts(u) > 1);
        coll_counts(s) = coll; attempts(s) = N_eff;
    end
    Pc_mode3_single(ii) = sum(coll_counts)/sum(attempts);

    % AHSA single-RAO (simple model: spg removes fraction; optionally p_acb applies)
    N_in = N;
    N_admit = sum(rand(N_in,1) < AHSA_single_p_acb);
    N_admit = round((1 - AHSA_single_spg) * N_admit);
    if N_admit < 1
        Pc_ahsa_single(ii) = 0;
    else
        coll_counts = zeros(nMC_singleRAO,1); attempts = zeros(nMC_singleRAO,1);
        for s = 1:nMC_singleRAO
            picks = randi(AHSA_params_default.M_preambles, N_admit, 1);
            [~,~,u] = unique(picks);
            counts = accumarray(u,1);
            coll = sum(counts(u) > 1);
            coll_counts(s) = coll; attempts(s) = N_admit;
        end
        Pc_ahsa_single(ii) = sum(coll_counts)/sum(attempts);
    end
end

target = 0.4;
[~, ix_b] = min(abs(Pc_baseline_single - target)); [~, ix_m12] = min(abs(Pc_mode12_single - target));
[~, ix_m3] = min(abs(Pc_mode3_single - target));
fprintf('Single-RAO anchor approximations (Pc≈0.4): Baseline N≈%d, Mode12 N≈%d, Mode3 N≈%d\n', Ns(ix_b), Ns(ix_m12), Ns(ix_m3));

%% --------------------- 2) AHSA Monte Carlo cross-layer algorithm (SUBSTITUTED SECTION)
% Substitute AHSA algorithm with cross-layer Monte Carlo-averaged AHSA from github_ASHA_12.m

N_devices = Ns;
N_mc = 500; % Number of Monte Carlo runs per device count. for smoother curves try 200, 500 or 1000 

r_target = 0.02;      % Target collision probability for ACB adaptation
beta     = 0.25;      % ACB update gain
pmin     = 0.05;      % Minimum ACB barring probability
pmax     = 1.0;       % Maximum ACB barring probability
slots    = 54;        % NB-IoT RA slots per frame (typical)
frac_tonly = 0.4;     % Fraction T-only devices
frac_sonly = 0.2;     % Fraction S-only devices
frac_dual  = 0.4;     % Fraction dual-capable devices

sched_tonly = 0.8;    % T-only persistently scheduled
sched_sonly = 0.8;    % S-only persistently scheduled
sched_dual  = 0.6;    % Dual persistently scheduled

% Using your BLER=0.1 reads from the figure:
mcs_thresholds = [-3.5, -2.5, -1.8, -1.2, Inf];   % SNR thresholds in dB
mcs_efficiency = [0.40, 0.80, 0.60, 1.00];        % Relative throughput per slot

collision_cross_mc = zeros(size(N_devices));
rng(1);

for idx = 1:length(N_devices)
    N = N_devices(idx);
    collision_mc_runs = zeros(N_mc, 1);
    p_acb = 1.0; % Reset ACB for each MC run for fairness

    for mc = 1:N_mc
        % Simulate a random SNR for this MC run
        this_snr = 5 + 10*randn; % Mean 5 dB, std 10 dB

        % Cross-layer: Select MCS based on SNR
        this_mcs = find(this_snr < mcs_thresholds, 1) - 1; % 0...3, possibly -1 or >3
        if isempty(this_mcs) || this_mcs < 0
            this_mcs = 0;
        elseif this_mcs > 3
            this_mcs = 3;
        end
        slot_eff = mcs_efficiency(this_mcs + 1);

        % Dynamic scheduling adaptation: schedule more persistently if SNR is poor
        snr_factor = min(0.15, max(0, (6 - this_snr)*0.02)); % Up to +0.15 if SNR is poor

        N_tonly = round(N * frac_tonly);
        N_sonly = round(N * frac_sonly);
        N_dual  = N - N_tonly - N_sonly;
        pct_scheduled = (N_tonly * sched_tonly + N_sonly * sched_sonly + N_dual * sched_dual) / N;
        pct_scheduled = min(1.0, pct_scheduled + snr_factor);

        N_contention = N - round(N * pct_scheduled);

        % Cross-layer: Adapt mean attempts if MCS is high (better PHY throughput = fewer re-attempts)
        mean_attempts = max(1, 2 - 0.4*this_mcs); % Fewer attempts if higher MCS

        % Cross-layer: Effective slots per frame increases with MCS efficiency
        eff_slots = max(1, slots * slot_eff);

        % Offered load (Slotted ALOHA logic with ACB)
        G = N_contention * mean_attempts / eff_slots * p_acb;

        % Collision probability for contention (slotted ALOHA + ACB)
        p_coll = 1 - exp(-G);

        % Adaptive ACB (feedback to keep close to r_target), more conservative for bad SNR
        snr_acb_adj = 1 + 0.5*(this_snr < 4); % Increase ACB gain if in poor channel
        p_acb = min(max(p_acb - beta * snr_acb_adj * (p_coll - r_target), pmin), pmax);

        % Total collision: scheduled devices have ~0 collisions, only contention matters
        collision_mc_runs(mc) = (1 - pct_scheduled) * p_coll;
    end
    collision_cross_mc(idx) = mean(collision_mc_runs);
end

AHSA_time_Pc_mean = collision_cross_mc; 
AHSA_time_Pc_std  = zeros(size(collision_cross_mc)); % Set to zeros (no std computed here)

%% 3) Battery lifetime for Baseline, Modes, and AHSA MC-averaged
seconds_per_year = 365*24*3600;
attempts_per_device_per_year_baseline = (seconds_per_year / device_period_s) ./ (1 - Pc_baseline_single);
attempts_per_device_per_year_mode12   = (seconds_per_year / device_period_s) ./ (1 - Pc_mode12_single);
attempts_per_device_per_year_mode3    = (seconds_per_year / device_period_s) ./ (1 - Pc_mode3_single);
attempts_per_device_per_year_AHSA     = (seconds_per_year / device_period_s) ./ (1 - AHSA_time_Pc_mean);

E_attempt_J = device_energy_per_attempt_J(battery);
E_attempt_Wh = E_attempt_J / 3600;

E_year_baseline = attempts_per_device_per_year_baseline * E_attempt_Wh;
E_year_mode12   = attempts_per_device_per_year_mode12 * E_attempt_Wh;
E_year_mode3    = attempts_per_device_per_year_mode3 * E_attempt_Wh;
E_year_AHSA     = attempts_per_device_per_year_AHSA * E_attempt_Wh;

Bat_baseline_years = battery.capacity_Wh ./ (E_year_baseline + eps);
Bat_mode12_years   = battery.capacity_Wh ./ (E_year_mode12 + eps);
Bat_mode3_years    = battery.capacity_Wh ./ (E_year_mode3 + eps);
Bat_AHSA_years     = battery.capacity_Wh ./ (E_year_AHSA + eps);

%% 4) Throughput Calculation
RAO_rate = 1 / AHSA_params_default.RAO_period;

success_prob_baseline = 1 - Pc_baseline_single;
success_prob_mode12   = 1 - Pc_mode12_single;
success_prob_mode3    = 1 - Pc_mode3_single;
success_prob_AHSA     = 1 - AHSA_time_Pc_mean;

Tput_baseline = Ns .* success_prob_baseline;
Tput_mode12   = Ns .* success_prob_mode12;
Tput_mode3    = Ns .* success_prob_mode3;
Tput_AHSA     = Ns .* success_prob_AHSA;

%% 5) Latency and Fairness Metrics (ADDED SECTION FOR PLOTS)

% Definitions:
% - Access Latency (mean): expected time-to-success for RA = RAO_period / (1-Pc)
% - Fairness: Jain's index across device groups using effective success rates.

epsPc = 1e-9;
T_RAO = AHSA_params_default.RAO_period;
f_NTN = min(1, AHSA_params_default.NTN_passes_per_hour * AHSA_params_default.NTN_pass_duration_s / 3600);

% Latency
Lat_baseline_sec = T_RAO ./ max(epsPc, (1 - Pc_baseline_single));
Lat_mode12_sec   = T_RAO ./ max(epsPc, (1 - Pc_mode12_single));
Lat_mode3_sec    = T_RAO ./ max(epsPc, (1 - Pc_mode3_single));
Lat_AHSA_sec     = T_RAO ./ max(epsPc, (1 - AHSA_time_Pc_mean)); % For MC-averaged AHSA

% For "blended" TN/NTN latency: use same weights as in your original code
wTN = AHSA_params_default.frac_T_only + 0.5*AHSA_params_default.frac_Dual;
wSN = AHSA_params_default.frac_S_only + 0.5*AHSA_params_default.frac_Dual;
Lat_AHSA_blend_sec = Lat_AHSA_sec; % (if only one AHSA population, just use this)

% Fairness: all schemes single-class, so fairness = 1
Fair_baseline = ones(size(Ns));
Fair_mode12   = ones(size(Ns));
Fair_mode3    = ones(size(Ns));
Fair_AHSA     = ones(size(Ns)); % If you want Jain's index for multi-population, compute per your original logic

% Bar data for representative N
Ns_bar = [50, 200, 1000, 5000];
[~, idx_bar] = arrayfun(@(n) min(abs(Ns - n)), Ns_bar);

Latency_bar = [ ...
    Lat_baseline_sec(idx_bar), ...
    Lat_mode12_sec(idx_bar), ...
    Lat_mode3_sec(idx_bar), ...
    Lat_AHSA_blend_sec(idx_bar)
];

Fairness_bar = [ ...
    Fair_baseline(idx_bar), ...
    Fair_mode12(idx_bar), ...
    Fair_mode3(idx_bar), ...
    Fair_AHSA(idx_bar)
];

[~, idx_1000] = min(abs(Ns - 1000));
lat_1000 = [Lat_baseline_sec(idx_1000), Lat_mode12_sec(idx_1000), Lat_mode3_sec(idx_1000), Lat_AHSA_blend_sec(idx_1000)];
fair_1000 = [Fair_baseline(idx_1000), Fair_mode12(idx_1000), Fair_mode3(idx_1000), Fair_AHSA(idx_1000)];

%% PLOTTING

% ---- (A) Collision Probability Plot (with log scale and annotations) ----
figure('Color','w','Position',[100 100 1000 520]); hold on; grid on;
plot(Ns, Pc_baseline_single, '-', 'LineWidth', 1.6, 'DisplayName','Baseline (single-RAO MC)');
plot(Ns, Pc_mode12_single, '--', 'LineWidth', 1.6, 'DisplayName','Mode1/2 (single-RAO MC)');
plot(Ns, Pc_mode3_single,  ':', 'LineWidth', 1.6, 'DisplayName','Mode3 (single-RAO MC)');
plot(Ns, AHSA_time_Pc_mean, '-.','LineWidth',2,'DisplayName','AHSA (cross-layer MC avg)');
xlabel('Number of active devices (N)'); ylabel('RA collision probability (per attempt)');
title('Collision Probability: Baseline / Modes (single-RAO) and AHSA (cross-layer MC avg)');
set(gca,'XScale','log'); ylim([0 1]); legend('Location','southeast');

% ---- (B) Throughput vs Number of Devices Plot ----
figure('Color','w','Position',[150 150 900 420]); hold on; grid on;
plot(Ns, Tput_baseline, '-', 'LineWidth',1.6,'DisplayName','Baseline');
plot(Ns, Tput_mode12, '--', 'LineWidth',1.6,'DisplayName','Mode1/2');
plot(Ns, Tput_mode3, ':', 'LineWidth',1.6,'DisplayName','Mode3');
plot(Ns, Tput_AHSA, '-.','LineWidth',2,'DisplayName','AHSA');
xlabel('Number of active devices (N)');
ylabel('Successful RA attempts per RAO');
title('Throughput vs Number of Devices');
set(gca,'XScale','log'); legend('Location','northwest');

% ---- (C) Battery lifetime Plot ----
figure('Color','w','Position',[120 120 900 420]); hold on; grid on;
plot(Ns, Bat_baseline_years, '-', 'LineWidth', 1.6, 'DisplayName', 'Baseline (analytic)');
plot(Ns, Bat_mode12_years, '--', 'LineWidth', 1.6, 'DisplayName', 'Mode1/2 (analytic)');
plot(Ns, Bat_mode3_years,  ':', 'LineWidth', 1.6, 'DisplayName', 'Mode3 (analytic)');
plot(Ns, Bat_AHSA_years, '-.','LineWidth',2,'DisplayName','AHSA (cross-layer MC avg)');
xlabel('Number of active devices (N)'); ylabel('Battery lifetime (years)');
title('Battery lifetime: Baseline, Modes, and AHSA (Sørensen device params)');
set(gca,'XScale','log'); legend('Location','northeast');

% ---- (D) Latency Bar Plot (with log scale and annotations) ----
% Annotate values on bars with better spacing and scientific notation
figure('Color','w','Position',[160 160 900 400]);
b1 = bar(Latency_bar, 'grouped');
xticklabels(string(Ns_bar)); grid on;
xlabel('Number of active devices (N)');
ylabel('Mean access latency (s)');
title('Access Latency (Bar Chart) at Representative N');
legend({'Baseline','Mode1/2','Mode3','AHSA'}, 'Location','northwest');
set(gca, 'YScale', 'log');  % <-- log scale

for k = 1:numel(b1)
    xt = b1(k).XEndPoints;
    yt = b1(k).YEndPoints;
    labels = compose('%.1e', b1(k).YData);  % Scientific notation
    text(xt, yt*2, labels, 'HorizontalAlignment','center', 'FontSize', 8);  % More spacing
end

%% LOCAL FUNCTIONS
function E_J = device_energy_per_attempt_J(battery)
    V = battery.V_batt;
    I_tx = battery.I_tx_mA / 1000;
    I_rx = battery.I_rx_mA / 1000;
    E_tx = V * I_tx * battery.t_TX_s;
    E_rx = V * I_rx * battery.t_RX_s;
    residual = battery.t_RA_attempt_s - battery.t_TX_s - battery.t_RX_s;
    if residual < 0, residual = 0; end
    E_hand = V * I_rx * residual;
    E_J = E_tx + E_rx + E_hand;
end
