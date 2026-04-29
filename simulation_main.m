clc; clearvars; close all;


%%  Parameter combinations

numberOfProducers_vec = [5, 10, 15, 20, 25];
numberOfReceivers_vec = [5, 10, 15];
numVehicles_vec       = 10;
Q_vec                 = [1, 2, 3];
env_bounds            = [0 400 0 400];
velocity              = 1;

% SA1 = slow/thorough cooling   |   SA2 = fast/aggressive cooling
SA_params(1).T0      = 500;   SA_params(2).T0      = 250;
SA_params(1).alpha   = 0.995; SA_params(2).alpha   = 0.8;
SA_params(1).maxIter = 2000;  SA_params(2).maxIter = 3000;
SA_params(1).minT    = 0.1;   SA_params(2).minT    = 0.2;

% Maximum vehicle slots - sets width of per-vehicle columns in CSV
MAX_V = max(numVehicles_vec);

%% Resume control  (set > 0 to skip already-completed combos)
start_from = 0;

%% Output folder
out_dir = ['results_', datestr(now, 'yyyy-mm-dd_HH-MM-SS')];
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
    fprintf('Created: %s\n', out_dir);
else
    fprintf('Exists:  %s\n', out_dir);
end

%% Load existing master if present, otherwise start fresh
master_mat = fullfile(out_dir, 'results_master.mat');
if isfile(master_mat)
    fprintf('Loading existing master data from %s\n', master_mat);
    load(master_mat);
else
    results = table();
end

%% Preallocate cell arrays if not loaded from master
n_combos = numel(numberOfProducers_vec) * numel(numberOfReceivers_vec) * ...
           numel(numVehicles_vec)        * numel(Q_vec);

if ~exist('all_Producers',   'var'), all_Producers   = cell(n_combos,1); end
if ~exist('all_Receivers',   'var'), all_Receivers   = cell(n_combos,1); end
if ~exist('all_graphs',      'var'), all_graphs      = cell(n_combos,1); end
if ~exist('all_sol_MILP',    'var'), all_sol_MILP    = cell(n_combos,1); end
if ~exist('all_sol_SA1',     'var'), all_sol_SA1     = cell(n_combos,1); end
if ~exist('all_sol_SA2',     'var'), all_sol_SA2     = cell(n_combos,1); end
if ~exist('all_routes_MILP', 'var'), all_routes_MILP = cell(n_combos,1); end
if ~exist('all_routes_SA1',  'var'), all_routes_SA1  = cell(n_combos,1); end
if ~exist('all_routes_SA2',  'var'), all_routes_SA2  = cell(n_combos,1); end
if ~exist('all_combo_tags',  'var'), all_combo_tags  = cell(n_combos,1); end
if ~exist('all_figs',        'var'), all_figs        = cell(n_combos,1); end


%%  Main loop

row_idx = 0;

for nP = numberOfProducers_vec
for nR = numberOfReceivers_vec
for nV = numVehicles_vec
for Q  = Q_vec

    row_idx = row_idx + 1;

    if row_idx < start_from
        fprintf('Skipping combo %d/%d (already done)\n', row_idx, n_combos);
        continue;
    end

    fprintf('\n=== Combo %d/%d | P=%d | R=%d | V=%d | Q=%d ===\n', ...
        row_idx, n_combos, nP, nR, nV, Q);

    combo_tag               = sprintf('P%d_R%d_V%d_Q%d', nP, nR, nV, Q);
    all_combo_tags{row_idx} = combo_tag;

    %% Default NaN values (written to CSV when a solver fails or times out)
    cost_milp = NaN;  t_milp = NaN;  vehicles_milp = NaN;
    cost_sa1  = NaN;  t_sa1  = NaN;  vehicles_sa1  = NaN;
    cost_sa2  = NaN;  t_sa2  = NaN;  vehicles_sa2  = NaN;

    % Per-vehicle travel costs in minutes (NaN = unused slot or solver failed)
    vc_milp = nan(1, MAX_V);
    vc_sa1  = nan(1, MAX_V);
    vc_sa2  = nan(1, MAX_V);

    routes_milp = {};  routes_sa1 = {};  routes_sa2 = {};
    solution    = [];  solution_SA1 = [];  solution_SA2 = [];
    Producers   = [];  Receivers = [];  D = [];  w = [];  fig = [];

    %% Generate environment
    try
        [Producers, fig, env_bounds_cur, dataset_name] = ...
            generate_distribuitors(nP, env_bounds, 2, 'data.mat');
        [Receivers, fig, env_bounds_cur] = ...
            generate_receivers(Producers, nR, 2, fig, env_bounds_cur, ...
                               'data.mat', dataset_name);
        all_Producers{row_idx} = Producers;
        all_Receivers{row_idx} = Receivers;
        all_figs{row_idx}      = fig;
    catch ME
        fprintf('ERROR generating environment: %s\n', ME.message);
        all_Producers{row_idx} = [];  all_Receivers{row_idx} = [];
        save_combo(out_dir, combo_tag, solution, solution_SA1, solution_SA2, ...
            routes_milp, routes_sa1, routes_sa2, ...
            Producers, Receivers, D, w, nP, nR, nV, Q, fig);
        results = accumulate_row(results, nP, nR, nV, Q, MAX_V, ...
            cost_milp, t_milp, vehicles_milp, vc_milp, ...
            cost_sa1,  t_sa1,  vehicles_sa1,  vc_sa1,  ...
            cost_sa2,  t_sa2,  vehicles_sa2,  vc_sa2,  ...
            out_dir, combo_tag);
        close all; continue;
    end

    %% Generate graph
    try
        [D, w, fig] = createGraph([Producers.coords Receivers.coords]', fig, velocity);
        all_graphs{row_idx}.D = D;
        all_graphs{row_idx}.w = w;
    catch ME
        fprintf('ERROR generating graph: %s\n', ME.message);
        all_graphs{row_idx} = [];
        save_combo(out_dir, combo_tag, solution, solution_SA1, solution_SA2, ...
            routes_milp, routes_sa1, routes_sa2, ...
            Producers, Receivers, D, w, nP, nR, nV, Q, fig);
        results = accumulate_row(results, nP, nR, nV, Q, MAX_V, ...
            cost_milp, t_milp, vehicles_milp, vc_milp, ...
            cost_sa1,  t_sa1,  vehicles_sa1,  vc_sa1,  ...
            cost_sa2,  t_sa2,  vehicles_sa2,  vc_sa2,  ...
            out_dir, combo_tag);
        close all; continue;
    end

    %% MILP 
    try
        tic_milp = tic;
        solution = solve_PD_byType_TW_capacity(Producers, Receivers, nV, w, Q);
        t_milp   = toc(tic_milp) ;   % wall-clock time in minutes

        if solution.exitflag == 1
            cost_milp     = solution.obj *velocity;              % travel cost -> minutes
            vehicles_milp = count_used_vehicles(solution.x, nV);
            routes_milp   = decode_routes_from_x(solution.x, Producers, Receivers);
            raw = solution.vehicle_costs(:)' / 60;          % per-vehicle -> minutes
            n   = min(nV, MAX_V);
            vc_milp(1:n) = raw(1:n);
            vc_milp(vc_milp == 0) = NaN;                   % unused slots -> NaN
            fprintf('MILP: cost=%.4f min | wall=%.4f  | vehicles=%d\n', ...
                    cost_milp, t_milp, vehicles_milp);
        else
            fprintf('MILP: no optimal solution (exitflag=%g)\n', solution.exitflag);
        end
    catch ME
        fprintf('ERROR in MILP: %s\n', ME.message);
        solution = [];
    end
    all_sol_MILP{row_idx}    = solution;
    all_routes_MILP{row_idx} = routes_milp;

    %%  SA param set 1 (slow cooling, thorough search) 
    try
        tic_sa1      = tic;
        solution_SA1 = solve_PD_SA(Producers, Receivers, nV, w, Q, SA_params(1));
        t_sa1        = toc(tic_sa1) ;   % wall-clock time in minutes

        if ~isempty(solution_SA1) && isfield(solution_SA1, 'obj')
            cost_sa1     = solution_SA1.obj *velocity;           % travel cost -> minutes
            vehicles_sa1 = count_used_vehicles(solution_SA1.x, nV);
            routes_sa1   = decode_routes_from_x(solution_SA1.x, Producers, Receivers);
            if isfield(solution_SA1, 'vehicle_costs')
                raw = solution_SA1.vehicle_costs(:)' *velocity;  % per-vehicle -> minutes
                n   = min(nV, MAX_V);
                vc_sa1(1:n) = raw(1:n);
                vc_sa1(vc_sa1 == 0) = NaN;
            end
            fprintf('SA1:  cost=%.4f min | wall=%.4f | vehicles=%d\n', ...
                    cost_sa1, t_sa1, vehicles_sa1);
        else
            fprintf('SA1:  no valid solution returned\n');
        end
    catch ME
        fprintf('ERROR in SA1: %s\n', ME.message);
        solution_SA1 = [];
    end
    all_sol_SA1{row_idx}    = solution_SA1;
    all_routes_SA1{row_idx} = routes_sa1;

    %%  SA param set 2 (fast cooling, aggressive search) 
    try
        tic_sa2      = tic;
        solution_SA2 = solve_PD_SA(Producers, Receivers, nV, w, Q, SA_params(2));
        t_sa2        = toc(tic_sa2) ;   % wall-clock time in minutes

        if ~isempty(solution_SA2) && isfield(solution_SA2, 'obj')
            cost_sa2     = solution_SA2.obj *velocity;           % travel cost -> minutes
            vehicles_sa2 = count_used_vehicles(solution_SA2.x, nV);
            routes_sa2   = decode_routes_from_x(solution_SA2.x, Producers, Receivers);
            if isfield(solution_SA2, 'vehicle_costs')
                raw = solution_SA2.vehicle_costs(:)' *velocity;  % per-vehicle -> minutes
                n   = min(nV, MAX_V);
                vc_sa2(1:n) = raw(1:n);
                vc_sa2(vc_sa2 == 0) = NaN;
            end
            fprintf('SA2:  cost=%.4f min | wall=%.4f | vehicles=%d\n', ...
                    cost_sa2, t_sa2, vehicles_sa2);
        else
            fprintf('SA2:  no valid solution returned\n');
        end
    catch ME
        fprintf('ERROR in SA2: %s\n', ME.message);
        solution_SA2 = [];
    end
    all_sol_SA2{row_idx}    = solution_SA2;
    all_routes_SA2{row_idx} = routes_sa2;

    %% Save per-combination data and accumulate summary row
    save_combo(out_dir, combo_tag, solution, solution_SA1, solution_SA2, ...
        routes_milp, routes_sa1, routes_sa2, ...
        Producers, Receivers, D, w, nP, nR, nV, Q, fig);

    results = accumulate_row(results, nP, nR, nV, Q, MAX_V, ...
        cost_milp, t_milp, vehicles_milp, vc_milp, ...
        cost_sa1,  t_sa1,  vehicles_sa1,  vc_sa1,  ...
        cost_sa2,  t_sa2,  vehicles_sa2,  vc_sa2,  ...
        out_dir, combo_tag);

    close all;
end
end
end
end

%% Save global summary CSV and master .mat
writetable(results, fullfile(out_dir, 'results_summary.csv'));
save(fullfile(out_dir, 'results_master.mat'), ...
    'all_Producers',   'all_Receivers',  'all_graphs',      ...
    'all_sol_MILP',    'all_sol_SA1',    'all_sol_SA2',     ...
    'all_routes_MILP', 'all_routes_SA1', 'all_routes_SA2',  ...
    'all_combo_tags',  'results');

fprintf('\nAll done. Results saved to: %s\n', out_dir);


%%
%%  Helper: count vehicles with at least one arc used
%%
function n = count_used_vehicles(x, numVehicles)
    n = 0;
    for k = 1:numVehicles
        if sum(round(x(:,:,k)), 'all') > 0
            n = n + 1;
        end
    end
end


%% 
%%  Helper: save per-combination .mat
%% 
function save_combo(out_dir, combo_tag, ...
        solution, solution_SA1, solution_SA2, ...
        routes_milp, routes_sa1, routes_sa2, ...
        Producers, Receivers, D, w, nP, nR, nV, Q, fig)
    mat_name = fullfile(out_dir, ['results_' combo_tag '.mat']);
    save(mat_name, ...
        'solution',    'solution_SA1', 'solution_SA2', ...
        'routes_milp', 'routes_sa1',   'routes_sa2',   ...
        'Producers',   'Receivers',    'D', 'w',        ...
        'nP', 'nR', 'nV', 'Q', 'combo_tag', 'fig');
end


%% 
%%  Helper: build one CSV row and append to master table
%%
%%  Column layout:
%%    Producers, Receivers, Vehicles, Capacity
%%    Cost_min_MILP,  Wall_min_MILP,  VehiclesUsed_MILP
%%    Cost_min_SA1,   Wall_min_SA1,   VehiclesUsed_SA1
%%    Cost_min_SA2,   Wall_min_SA2,   VehiclesUsed_SA2
%%    Dev_SA1_pct,    Dev_SA2_pct     (NaN when MILP not feasible)
%%    VehCost_min_MILP_Vk, VehCost_min_SA1_Vk, VehCost_min_SA2_Vk
%%      for k = 1 .. MAX_V  (NaN = vehicle unused or solver failed)
%% =========================================================
function results = accumulate_row(results, nP, nR, nV, Q, MAX_V, ...
        cost_milp, t_milp, vehicles_milp, vc_milp, ...
        cost_sa1,  t_sa1,  vehicles_sa1,  vc_sa1,  ...
        cost_sa2,  t_sa2,  vehicles_sa2,  vc_sa2,  ...
        out_dir, combo_tag)

    % Deviation (%) from MILP optimum — NaN when MILP not feasible
    if ~isnan(cost_milp) && cost_milp > 0
        dev_sa1 = (cost_sa1 - cost_milp) / cost_milp * 100;
        dev_sa2 = (cost_sa2 - cost_milp) / cost_milp * 100;
    else
        dev_sa1 = NaN;
        dev_sa2 = NaN;
    end

    % Fixed summary columns
    fixed = table(nP, nR, nV, Q, ...
        cost_milp, t_milp, vehicles_milp, ...
        cost_sa1,  t_sa1,  vehicles_sa1,  ...
        cost_sa2,  t_sa2,  vehicles_sa2,  ...
        dev_sa1,   dev_sa2, ...
        'VariableNames', { ...
            'Producers', 'Receivers', 'Vehicles', 'Capacity',      ...
            'Cost_min_MILP', 'Wall_min_MILP', 'VehiclesUsed_MILP', ...
            'Cost_min_SA1',  'Wall_min_SA1',  'VehiclesUsed_SA1',  ...
            'Cost_min_SA2',  'Wall_min_SA2',  'VehiclesUsed_SA2',  ...
            'Dev_SA1_pct', 'Dev_SA2_pct'});

    % Per-vehicle cost columns grouped by vehicle index (MILP/SA1/SA2 side by side)
    veh_data  = [];
    veh_names = {};
    for k = 1:MAX_V
        veh_data  = [veh_data, vc_milp(k), vc_sa1(k), vc_sa2(k)]; %#ok<AGROW>
        veh_names = [veh_names, ...
            sprintf('VehCost_min_MILP_V%d', k), ...
            sprintf('VehCost_min_SA1_V%d',  k), ...
            sprintf('VehCost_min_SA2_V%d',  k)]; 
    end
    veh_table = array2table(veh_data, 'VariableNames', veh_names);

    combo_table = [fixed, veh_table];
    writetable(combo_table, fullfile(out_dir, ['results_' combo_tag '.csv']));
    results = [results; combo_table];
end
