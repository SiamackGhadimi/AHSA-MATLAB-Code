% AHSA_Config_Examples.m
% Configuration examples for different use cases of the enhanced AHSA simulation
%
% This file provides pre-configured setups for common simulation scenarios
% Copy the desired configuration to your main simulation script

%% Example 1: Quick Validation Test
% Fast execution for initial testing and validation
function config = quick_test_config()
    config = struct();
    config.enhanced_mc = true;
    config.mc_trials = 500;             % Reduced for speed
    config.confidence_level = 0.95;
    config.stochastic_effects = true;
    config.real_data_comparison = true;
    config.data_source = 'synthetic';   % Fast synthetic data
    config.parameter_sweep = false;     % Disabled for speed
    config.sweep_resolution = 10;
    config.sota_comparison = true;
    config.sota_algorithm = 'drl';
    config.enhanced_plots = true;
    config.save_plots = false;
    config.legacy_mode = false;
end

%% Example 2: Comprehensive Research Analysis
% Full-featured analysis for research publications
function config = research_analysis_config()
    config = struct();
    config.enhanced_mc = true;
    config.mc_trials = 5000;            % High precision
    config.confidence_level = 0.95;
    config.stochastic_effects = true;
    config.real_data_comparison = true;
    config.data_source = 'martinez2019'; % Real field trial data
    config.parameter_sweep = true;      % Full parameter exploration
    config.sweep_resolution = 25;       % High resolution
    config.sota_comparison = true;
    config.sota_algorithm = 'drl';
    config.enhanced_plots = true;
    config.save_plots = true;           % Save all results
    config.legacy_mode = false;
end

%% Example 3: Algorithm Benchmarking
% Focus on comparing multiple SOTA algorithms
function config = algorithm_benchmark_config()
    config = struct();
    config.enhanced_mc = true;
    config.mc_trials = 2000;
    config.confidence_level = 0.95;
    config.stochastic_effects = true;
    config.real_data_comparison = false; % Focus on algorithms
    config.data_source = 'synthetic';
    config.parameter_sweep = false;
    config.sweep_resolution = 15;
    config.sota_comparison = true;
    config.sota_algorithm = 'all';      % Compare all algorithms
    config.enhanced_plots = true;
    config.save_plots = true;
    config.legacy_mode = false;
end

%% Example 4: Parameter Optimization Study
% Focus on parameter sweep and optimization
function config = parameter_study_config()
    config = struct();
    config.enhanced_mc = true;
    config.mc_trials = 1000;            % Moderate precision
    config.confidence_level = 0.95;
    config.stochastic_effects = true;
    config.real_data_comparison = false;
    config.data_source = 'synthetic';
    config.parameter_sweep = true;      % Main focus
    config.sweep_resolution = 30;       % High resolution
    config.sota_comparison = false;     % Disabled for speed
    config.sota_algorithm = 'drl';
    config.enhanced_plots = true;
    config.save_plots = true;
    config.legacy_mode = false;
end

%% Example 5: Real-World Validation Study
% Focus on validation against field trial data
function config = validation_study_config()
    config = struct();
    config.enhanced_mc = true;
    config.mc_trials = 3000;
    config.confidence_level = 0.95;
    config.stochastic_effects = true;
    config.real_data_comparison = true; % Main focus
    config.data_source = '3gpp_tr38811'; % Standardized data
    config.parameter_sweep = false;
    config.sweep_resolution = 20;
    config.sota_comparison = true;
    config.sota_algorithm = 'fuzzy';
    config.enhanced_plots = true;
    config.save_plots = true;
    config.legacy_mode = false;
end

%% Example 6: Legacy Compatibility Mode
% Run with original behavior for comparison
function config = legacy_compatibility_config()
    config = struct();
    config.enhanced_mc = false;         % Disabled
    config.mc_trials = 2000;
    config.confidence_level = 0.95;
    config.stochastic_effects = false;  % Disabled
    config.real_data_comparison = false; % Disabled
    config.data_source = 'synthetic';
    config.parameter_sweep = false;     % Disabled
    config.sweep_resolution = 10;
    config.sota_comparison = false;     % Disabled
    config.sota_algorithm = 'drl';
    config.enhanced_plots = false;      % Disabled
    config.save_plots = false;
    config.legacy_mode = true;          % Original behavior
end

%% Example 7: High-Performance Computing Setup
% Configuration for HPC clusters or powerful workstations
function config = hpc_config()
    config = struct();
    config.enhanced_mc = true;
    config.mc_trials = 10000;           % Maximum precision
    config.confidence_level = 0.99;     % Higher confidence
    config.stochastic_effects = true;
    config.real_data_comparison = true;
    config.data_source = 'martinez2019';
    config.parameter_sweep = true;
    config.sweep_resolution = 50;       % Maximum resolution
    config.sota_comparison = true;
    config.sota_algorithm = 'all';
    config.enhanced_plots = true;
    config.save_plots = true;
    config.legacy_mode = false;
end

%% Example 8: Custom Data Analysis
% Template for analyzing your own field trial data
function config = custom_data_config()
    config = struct();
    config.enhanced_mc = true;
    config.mc_trials = 3000;
    config.confidence_level = 0.95;
    config.stochastic_effects = true;
    config.real_data_comparison = true;
    config.data_source = 'csv';         % Use custom CSV file
    config.custom_data_file = 'my_field_data.csv'; % Specify your file
    config.parameter_sweep = true;
    config.sweep_resolution = 20;
    config.sota_comparison = true;
    config.sota_algorithm = 'drl';
    config.enhanced_plots = true;
    config.save_plots = true;
    config.legacy_mode = false;
end

%% Usage Instructions:
%
% 1. Choose the appropriate configuration for your use case
% 2. Copy the configuration to your main script:
%
%    config = quick_test_config();
%    % Then run your simulation with this config
%
% 3. Modify parameters as needed for your specific requirements
%
% 4. For custom data analysis:
%    - Place your CSV file in the same directory
%    - Format: [N, collision_prob, energy, delay, loss] (one row per data point)
%    - Use custom_data_config() and set config.custom_data_file
%
% 5. Performance guidelines:
%    - quick_test_config(): ~1-2 minutes runtime
%    - research_analysis_config(): ~10-15 minutes runtime  
%    - hpc_config(): ~30-60 minutes runtime
%
% 6. Memory requirements:
%    - quick_test_config(): ~500MB RAM
%    - research_analysis_config(): ~2GB RAM
%    - hpc_config(): ~4GB RAM

%% Custom Configuration Template
% Use this template to create your own configuration
function config = custom_config_template()
    config = struct();
    
    % Monte Carlo settings
    config.enhanced_mc = true;           % true/false
    config.mc_trials = 2000;             % 100-10000
    config.confidence_level = 0.95;      % 0.90, 0.95, 0.99
    config.stochastic_effects = true;    % true/false
    
    % Real-world data comparison
    config.real_data_comparison = true;  % true/false
    config.data_source = 'synthetic';    % 'martinez2019', '3gpp_tr38811', 'csv', 'mat', 'synthetic'
    
    % Parameter sweep
    config.parameter_sweep = false;      % true/false
    config.sweep_resolution = 20;        % 10-50
    
    % SOTA comparison
    config.sota_comparison = true;       % true/false
    config.sota_algorithm = 'drl';       % 'drl', 'fuzzy', 'qlearning', 'pcsma', 'ml', 'all'
    
    % Visualization and output
    config.enhanced_plots = true;        % true/false
    config.save_plots = false;           % true/false
    config.legacy_mode = false;          % true/false
end