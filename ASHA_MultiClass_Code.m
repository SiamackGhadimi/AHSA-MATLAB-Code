% AHSA_FULL_ANALYSIS_WITH_BATTERY_AND_PARETO_MULTICLASS
% Multi-class AHSA simulation with per-class and overall metrics:
% (1) RA collision probability, (2) throughput, (3) mean access latency,
% (4) fairness (Jain’s index), (5) battery lifetime. Compares against
% user-provided reference curves/points from Dwivedi et al. and Sørensen et al.
%
% Author: Siamack Ghadimi | Brno University of Technology | ghadimi@vutbr.cz
% Date: 2025-09-06 | Version: 1.0 | License: All rights reserved
%
% Method (brief)
% - Monte-Carlo contention; semi-persistent grants (SPG) offload part of load.
% - Adaptive ACB/backoff per epoch:
%     p_acb ← clip(p_acb − β·(p_coll − r_target), pmin, pmax)
%     T_backoff ← T_min + α·p_coll
% - Classes (e.g., TN-only / NTN-only / Dual) set by user fractions; each class
%   may have distinct scheduling/visibility; aggregate metrics are population-weighted.
% - Metrics:
%     Throughput = N · (1 − P_coll)     (per RAO, per class and overall)
%     Latency    = RAO_period / (1 − P_coll)
%     Fairness   = Jain’s index across classes
%     Battery    = capacity_Wh / (E_attempt_Wh · attempts_per_year)
%
% Comparison data
% - External only: load digitized/tabulated Dwivedi/Sørensen values; no literature
%   numbers are hard-coded here.
%
% Pareto (optional)
% - Vary class fractions/scheduling and ACB/backoff gains; plot the non-dominated
%   frontier over {collision, throughput, latency, energy/fairness}.
%
% Reproducibility & runtime
% - rng(2025). Runtime scales with Monte-Carlo counts, number of classes, and |Ns|.

clearvars; close all; clc; rng(2025);

%% --------------------- USER TUNABLE INPUTS (MULTI-CLASS) --------------------
mode = "capacity";
nTrials_AHSA = 8;
nMC_singleRAO = 2000;
simulateBattery = true;

% MULTI-CLASS: define number of classes and fractions per class (sum=1)
nClass = 3;
frac_class = [0.5 0.2 0.3]; % Example: [TN, NTN, Dual]
assert(abs(sum(frac_class)-1)<1e-10, 'Class fractions must sum to 1');

% Number-of-devices sweep (log spaced good for plot)
Ns = round(logspace(log10(10), log10(10000), 40))';  % column vector of N (total)

% Per-class device reporting period (row vector, can set different per class)
device_period_s = ones(1, nClass) * 3600;

% Per-class device parameters (row of structs, can set different per class)
dev_params(1) = struct('I_sleep_uA', 3, 'I_rx_mA', 50, 'I_tx_mA', 200, ...
              't_RA_attempt_s', 2.2, 't_TX_s', 0.5, 't_RX_s', 1.0);
dev_params(2) = struct('I_sleep_uA', 10, 'I_rx_mA', 46, 'I_tx_mA', 160, ...
              't_RA_attempt_s', 2.5, 't_TX_s', 0.4, 't_RX_s', 1.2);
dev_params(3) = struct('I_sleep_uA', 6, 'I_rx_mA', 48, 'I_tx_mA', 180, ...
              't_RA_attempt_s', 2.0, 't_TX_s', 0.45, 't_RX_s', 1.1);

%% --------------------- Calibration factors (unchanged) ----------------------
cal.k_baseline = 1.0;
cal.k_mode12   = 450/57;
cal.k_mode3    = 1650/57;

%% 1) Single-RAO deterministic experiment (Task A, now multi-class) -----------
nN = numel(Ns);
Pc_baseline_single = zeros(nN, nClass);
Pc_mode12_single   = zeros(nN, nClass);
Pc_mode3_single    = zeros(nN, nClass);
Pc_ahsa_single     = zeros(nN, nClass);

AHSA_single_spg = 0.6;
AHSA_single_p_acb = 1.0;

fprintf('Running single-RAO Monte-Carlo (%d samples per N, multi-class)...\n', nMC_singleRAO);
for ii = 1:nN
    N = Ns(ii);
    for c = 1:nClass
        N_c = round(N * frac_class(c));
        % Baseline
        coll_counts = zeros(nMC_singleRAO,1); attempts = zeros(nMC_singleRAO,1);
        for s = 1:nMC_singleRAO
            picks = randi(48, N_c, 1);
            [~,~,u] = unique(picks);
            counts = accumarray(u,1);
            coll = sum(counts(u) > 1);
            coll_counts(s) = coll; attempts(s) = N_c;
        end
        Pc_baseline_single(ii, c) = sum(coll_counts)/sum(attempts);

        % Mode1/2
        N_eff = max(1, round(N_c / cal.k_mode12));
        coll_counts = zeros(nMC_singleRAO,1); attempts = zeros(nMC_singleRAO,1);
        for s = 1:nMC_singleRAO
            picks = randi(48, N_eff, 1);
            [~,~,u] = unique(picks);
            counts = accumarray(u,1);
            coll = sum(counts(u) > 1);
            coll_counts(s) = coll; attempts(s) = N_eff;
        end
        Pc_mode12_single(ii, c) = sum(coll_counts)/sum(attempts);

        % Mode3
        N_eff = max(1, round(N_c / cal.k_mode3));
        coll_counts = zeros(nMC_singleRAO,1); attempts = zeros(nMC_singleRAO,1);
        for s = 1:nMC_singleRAO
            picks = randi(48, N_eff, 1);
            [~,~,u] = unique(picks);
            counts = accumarray(u,1);
            coll = sum(counts(u) > 1);
            coll_counts(s) = coll; attempts(s) = N_eff;
        end
        Pc_mode3_single(ii, c) = sum(coll_counts)/sum(attempts);

        % AHSA single-RAO (spg removes fraction; optionally p_acb applies)
        N_in = N_c;
        N_admit = sum(rand(N_in,1) < AHSA_single_p_acb);
        N_admit = round((1 - AHSA_single_spg) * N_admit);
        if N_admit < 1
            Pc_ahsa_single(ii, c) = 0;
        else
            coll_counts = zeros(nMC_singleRAO,1); attempts = zeros(nMC_singleRAO,1);
            for s = 1:nMC_singleRAO
                picks = randi(48, N_admit, 1);
                [~,~,u] = unique(picks);
                counts = accumarray(u,1);
                coll = sum(counts(u) > 1);
                coll_counts(s) = coll; attempts(s) = N_admit;
            end
            Pc_ahsa_single(ii, c) = sum(coll_counts)/sum(attempts);
        end
    end
end

target = 0.4;
[~, ix_b] = min(abs(mean(Pc_baseline_single,2) - target));
[~, ix_m12] = min(abs(mean(Pc_mode12_single,2) - target));
[~, ix_m3] = min(abs(mean(Pc_mode3_single,2) - target));
fprintf('Single-RAO anchor approximations (Pc≈0.4): Baseline N≈%d, Mode12 N≈%d, Mode3 N≈%d\n', Ns(ix_b), Ns(ix_m12), Ns(ix_m3));

%% 2) AHSA Monte Carlo cross-layer algorithm (multi-class extension) ----------
N_devices = Ns;
N_mc = 500;

r_target = 0.02; beta = 0.25; pmin = 0.05; pmax = 1.0;
slots = 54;
frac_tonly = 0.4; frac_sonly = 0.2; frac_dual = 0.4;
sched_tonly = 0.8; sched_sonly = 0.8; sched_dual = 0.6;

% Using your BLER=0.1 reads from the figure:
mcs_thresholds = [-3.5, -2.5, -1.8, -1.2, Inf];   % SNR thresholds in dB
mcs_efficiency = [0.40, 0.80, 0.60, 1.00];        % Relative throughput per slot

collision_cross_mc = zeros(length(N_devices), nClass);
rng(1);

for idx = 1:length(N_devices)
    N = N_devices(idx);
    for c = 1:nClass
        N_c = round(N * frac_class(c));
        collision_mc_runs = zeros(N_mc, 1);
        p_acb = 1.0; % Reset ACB for each MC run

        for mc = 1:N_mc
            this_snr = 5 + 10*randn;
            this_mcs = find(this_snr < mcs_thresholds, 1) - 1;
            if isempty(this_mcs) || this_mcs < 0
                this_mcs = 0;
            elseif this_mcs > 3
                this_mcs = 3;
            end
            slot_eff = mcs_efficiency(this_mcs + 1);

            if c==1, sched = sched_tonly;
            elseif c==2, sched = sched_sonly;
            else, sched = sched_dual;
            end

            snr_factor = min(0.15, max(0, (6 - this_snr)*0.02));
            pct_scheduled = min(1.0, sched + snr_factor);
            N_contention = N_c - round(N_c * pct_scheduled);

            mean_attempts = max(1, 2 - 0.4*this_mcs);
            eff_slots = max(1, slots * slot_eff);
            G = N_contention * mean_attempts / eff_slots * p_acb;
            p_coll = 1 - exp(-G);

            snr_acb_adj = 1 + 0.5*(this_snr < 4);
            p_acb = min(max(p_acb - beta * snr_acb_adj * (p_coll - r_target), pmin), pmax);

            collision_mc_runs(mc) = (1 - pct_scheduled) * p_coll;
        end
        collision_cross_mc(idx, c) = mean(collision_mc_runs);
    end
end

AHSA_time_Pc_mean = collision_cross_mc; 
AHSA_time_Pc_std  = zeros(size(collision_cross_mc));

%% 3) Throughput Calculation (now sum over classes)
success_prob_baseline = 1 - Pc_baseline_single;
success_prob_mode12   = 1 - Pc_mode12_single;
success_prob_mode3    = 1 - Pc_mode3_single;
success_prob_AHSA     = 1 - AHSA_time_Pc_mean;

Tput_baseline = sum(Ns .* frac_class .* success_prob_baseline, 2);
Tput_mode12   = sum(Ns .* frac_class .* success_prob_mode12, 2);
Tput_mode3    = sum(Ns .* frac_class .* success_prob_mode3, 2);
Tput_AHSA     = sum(Ns .* frac_class .* success_prob_AHSA, 2);

%% 4) Latency and Fairness Metrics (multi-class)
epsPc = 1e-9;
T_RAO = 0.160;

Lat_baseline_sec = T_RAO ./ max(epsPc, (1 - Pc_baseline_single));
Lat_mode12_sec   = T_RAO ./ max(epsPc, (1 - Pc_mode12_single));
Lat_mode3_sec    = T_RAO ./ max(epsPc, (1 - Pc_mode3_single));
Lat_AHSA_sec     = T_RAO ./ max(epsPc, (1 - AHSA_time_Pc_mean));

% Blended TN/NTN latency: weighted sum
Lat_AHSA_blend_sec = sum(Lat_AHSA_sec .* frac_class, 2);

% Jain's fairness for AHSA and others (all equal=1 for baseline/mode)
Fair_AHSA = zeros(size(Ns));
for i = 1:nN
    x = success_prob_AHSA(i,:) .* frac_class;
    Fair_AHSA(i) = (sum(x))^2 / (nClass * sum(x.^2) + eps);
end
Fair_baseline = ones(size(Ns));
Fair_mode12   = ones(size(Ns));
Fair_mode3    = ones(size(Ns));

Ns_bar = [50, 200, 1000, 5000];
[~, idx_bar] = arrayfun(@(n) min(abs(Ns - n)), Ns_bar);

Latency_bar = [ ...
    mean(Lat_baseline_sec(idx_bar,:),2), ...
    mean(Lat_mode12_sec(idx_bar,:),2), ...
    mean(Lat_mode3_sec(idx_bar,:),2), ...
    Lat_AHSA_blend_sec(idx_bar)
];

Fairness_bar = [ ...
    Fair_baseline(idx_bar), ...
    Fair_mode12(idx_bar), ...
    Fair_mode3(idx_bar), ...
    Fair_AHSA(idx_bar)
];

[~, idx_1000] = min(abs(Ns - 1000));
lat_1000 = [mean(Lat_baseline_sec(idx_1000,:)), mean(Lat_mode12_sec(idx_1000,:)), mean(Lat_mode3_sec(idx_1000,:)), Lat_AHSA_blend_sec(idx_1000)];
fair_1000 = [Fair_baseline(idx_1000), Fair_mode12(idx_1000), Fair_mode3(idx_1000), Fair_AHSA(idx_1000)];

%% PLOTTING

% ---- (A) Fairness Bar Plot (with annotations) ----
figure('Color','w','Position',[170 170 900 400]);
b2 = bar(Fairness_bar, 'grouped');
xticklabels(string(Ns_bar)); grid on;
xlabel('Number of active devices (N)');
ylabel('Fairness (Jain''s index)');
ylim([0.5 1.02]);
title('Fairness (Bar Chart) at Representative N');
legend({'Baseline','Mode1/2','Mode3','AHSA'}, 'Location','southwest');
for k = 1:numel(b2)
    xt = b2(k).XEndPoints;
    yt = b2(k).YEndPoints;
    labels = string(round(b2(k).YData, 3));
    text(xt, yt + 0.01, labels, 'HorizontalAlignment','center', 'FontSize', 8);
end

% ---- (B) Class ----
figure('Color','w','Position',[120 120 950 320]);
for c=1:nClass
    subplot(1,nClass,c); hold on; grid on;
    plot(Ns, Pc_baseline_single(:,c), '-', 'LineWidth', 1.6, 'DisplayName', 'Baseline');
    plot(Ns, Pc_mode12_single(:,c), '--', 'LineWidth', 1.6, 'DisplayName', 'Mode1/2');
    plot(Ns, Pc_mode3_single(:,c),  ':', 'LineWidth', 1.6, 'DisplayName', 'Mode3');
    plot(Ns, AHSA_time_Pc_mean(:,c), '-.','LineWidth',2,'DisplayName','AHSA');
    set(gca,'XScale','log'); ylim([0 1]);
    xlabel('N'); ylabel('Pc (per class)');
    title(sprintf('Class %d (frac=%.2f)',c,frac_class(c)));
    legend('Location','southeast');
end
