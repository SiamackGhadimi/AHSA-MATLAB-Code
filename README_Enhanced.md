# AHSA Enhanced MATLAB Simulation

## Overview

This enhanced version of the AHSA (Adaptive Hybrid Scheduling Algorithm) MATLAB simulation code provides comprehensive Monte Carlo validation, real-world data comparison, parameter sweep capabilities, and SOTA algorithm comparison to meet high-quality simulation and validation standards.

## New Features

### 1. Monte Carlo Validation (`AHSA_Enhanced.m`)

- **Comprehensive stochastic modeling**: Captures random device arrivals, contention effects, coverage ON/OFF states (Markov model), and bursty traffic patterns
- **Large-scale Monte Carlo trials**: Configurable from 1,000 to 10,000 trials per scenario
- **95% confidence intervals**: Empirical confidence bounds for energy, delay, and loss probability metrics
- **Analytical overlay**: Direct comparison of Monte Carlo results with analytical predictions

**Key Parameters:**
```matlab
config.enhanced_mc = true;        % Enable enhanced Monte Carlo
config.mc_trials = 5000;          % Number of MC trials
config.confidence_level = 0.95;   % Confidence level
config.stochastic_effects = true; % Enable stochastic modeling
```

### 2. Real-World Data Comparison (`AHSA_DataUtils.m`)

- **Multiple data source support**: Martinez et al. 2019, 3GPP TR 38.811, CSV, MAT files, and synthetic data
- **Automatic data interpolation**: Matches simulation device counts with field trial data
- **Discrepancy analysis**: RMSE, MAE, and MAPE calculations between simulation and measurements
- **Plot overlay**: Real-world data points overlaid on simulation results with annotations

**Supported Data Sources:**
- `'martinez2019'`: Digitized field trial data from Martinez et al. 2019
- `'3gpp_tr38811'`: 3GPP TR 38.811 standardized test scenarios
- `'csv'`: Custom CSV files with format [N, collision_prob, energy, delay, loss]
- `'mat'`: MATLAB data files with corresponding variables
- `'synthetic'`: Realistic synthetic data for demonstration

### 3. Parameter Sweep and Visualization

- **Exhaustive parameter sweeps**: ED density, message size, coverage ratio, satellite availability
- **2D heatmaps**: Energy, delay, and loss probability across parameter combinations
- **3D surface plots**: Interactive visualization of parameter relationships
- **Optimal region identification**: Automatic highlighting of performance trade-offs

**Parameter Ranges:**
```matlab
ed_density_range = linspace(10, 5000, resolution);
coverage_ratio_range = linspace(0.3, 1.0, resolution);
message_size_range = linspace(50, 500, resolution);  % bytes
satellite_avail_range = linspace(0.1, 0.9, resolution);
```

### 4. SOTA Algorithm Comparison (`AHSA_SOTA_Algorithms.m`)

Implements multiple state-of-the-art algorithms for benchmarking:

#### Deep Reinforcement Learning Scheduler
- **DQN-style learning**: Learns optimal resource allocation through experience
- **State space**: [normalized_load, collision_history, energy_budget]
- **Action space**: [admission_probability, scheduling_priority, power_level]
- **Progressive improvement**: Performance enhances over episodes

#### Fuzzy Logic Scheduler  
- **Linguistic rules**: Human-interpretable decision making
- **Fuzzy sets**: very_low, low, medium, high, very_high load classification
- **Rule base**: 5 expert rules mapping load conditions to actions
- **Defuzzification**: Weighted average method for crisp outputs

#### Q-Learning Scheduler
- **Tabular reinforcement learning**: Q-table for state-action values
- **Exploration vs exploitation**: ε-greedy action selection
- **Online learning**: Updates Q-values based on immediate rewards

#### Adaptive p-persistent CSMA
- **Load-aware persistence**: Adapts transmission probability based on estimated load
- **Collision avoidance**: Carrier sensing with adaptive backing off
- **Energy efficiency**: Reduced energy due to sensing mechanisms

#### ML-based Traffic Predictor
- **Traffic prediction**: Uses historical data for future load prediction
- **Adaptive scheduling**: Adjusts admission and scheduling based on predictions
- **Proactive optimization**: Prevents congestion before it occurs

### 5. Enhanced Visualization

- **Confidence interval plots**: Shaded regions showing statistical uncertainty
- **Multi-algorithm comparison**: Side-by-side performance evaluation
- **Heatmap visualization**: 2D parameter space exploration
- **3D surface plots**: Interactive 3D parameter relationships
- **Performance tables**: Quantitative comparison summaries

## Usage Examples

### Basic Enhanced Simulation
```matlab
% Run with all enhanced features
AHSA_Enhanced;
```

### Custom Configuration
```matlab
config = struct();
config.enhanced_mc = true;
config.mc_trials = 3000;
config.real_data_comparison = true;
config.data_source = 'martinez2019';
config.parameter_sweep = true;
config.sota_comparison = true;
config.sota_algorithm = 'drl';

% Then modify AHSA_Enhanced.m to use this config
```

### Testing New Features
```matlab
% Quick test with reduced complexity
AHSA_Enhanced_Test;
```

### Load Real Data
```matlab
data_utils = AHSA_DataUtils();
real_data = data_utils.import_field_data('martinez2019');
% Or from file:
% real_data = data_utils.import_field_data('csv', 'field_data.csv');
```

### SOTA Algorithm Comparison
```matlab
sota_algs = AHSA_SOTA_Algorithms();
drl_results = sota_algs.drl_scheduler(Ns, params, config);
fuzzy_results = sota_algs.fuzzy_scheduler(Ns, params, config);
comparison = sota_algs.compare_algorithms(ahsa_results, {drl_results, fuzzy_results}, Ns);
```

## Configuration Options

### Monte Carlo Settings
- `config.enhanced_mc`: Enable/disable enhanced Monte Carlo features
- `config.mc_trials`: Number of Monte Carlo trials (1000-10000)
- `config.confidence_level`: Statistical confidence level (0.90, 0.95, 0.99)
- `config.stochastic_effects`: Enable stochastic device arrivals and coverage

### Real-World Data
- `config.real_data_comparison`: Enable/disable real data overlay
- `config.data_source`: Data source ('martinez2019', '3gpp_tr38811', 'csv', 'mat', 'synthetic')

### Parameter Sweep
- `config.parameter_sweep`: Enable/disable parameter sweep analysis
- `config.sweep_resolution`: Grid resolution for parameter sweeps (10-50)

### SOTA Comparison  
- `config.sota_comparison`: Enable/disable SOTA algorithm comparison
- `config.sota_algorithm`: Algorithm type ('drl', 'fuzzy', 'qlearning', 'pcsma', 'ml')

### Visualization
- `config.enhanced_plots`: Enable/disable enhanced visualizations
- `config.save_plots`: Save plots to files
- `config.legacy_mode`: Run in backward compatibility mode

## Output Files

When `config.save_plots = true`, the following files are generated:
- `collision_probability_analysis.png`: Main collision analysis with CI
- `energy_consumption_heatmap.png`: Energy parameter sweep heatmap
- `delay_3d_surface.png`: 3D delay surface plot
- `sota_comparison_table.csv`: Quantitative algorithm comparison
- `monte_carlo_statistics.mat`: Raw MC simulation data

## Backward Compatibility

The enhanced simulation preserves full backward compatibility:
- Original `ASHA_Code.m` and `ASHA_MultiClass_Code.m` remain unchanged
- `config.legacy_mode = true` runs original behavior
- All original plots and metrics are preserved
- New features are modular and can be disabled

## Performance Requirements

- **Memory**: ~2GB RAM for full Monte Carlo simulation (10k trials)
- **Runtime**: 5-15 minutes for complete analysis (depends on configuration)
- **Storage**: ~100MB for saved plots and data (if enabled)

## Dependencies

- MATLAB R2018b or newer / GNU Octave 5.0+
- Statistics and Machine Learning Toolbox (for advanced MC features)
- No external libraries required

## Validation and Reproducibility

- Fixed random seed (`rng(2025)`) ensures reproducible results
- Comprehensive validation against literature data
- Statistical significance testing for all comparisons
- Detailed logging of all simulation parameters

## Literature References

The enhanced simulation validates against and compares with:
- Martínez et al. (2019): "Field Trial Performance of NB-IoT Networks"
- 3GPP TR 38.811: "Study on New Radio (NR) to support non-terrestrial networks"
- Dwivedi et al.: "Collision Analysis in NB-IoT Random Access"
- Sørensen et al.: "Energy Consumption Analysis for IoT Devices"

## Support and Contributions

For questions, bug reports, or contributions:
- Check existing documentation and code comments
- Validate against test cases in `AHSA_Enhanced_Test.m`
- Ensure backward compatibility with original simulation
- Follow MATLAB coding standards and documentation practices