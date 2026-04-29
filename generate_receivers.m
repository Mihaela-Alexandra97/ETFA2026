function [Receivers, fig, env_bounds] = ...
    generate_receivers(Producers, n_new, method, fig, ...
                       env_bounds, mat_filename, dataset_name)

  %function to generate locations where items are delivered
%Method has the following values 1-for selection with mouse, 2-for
%completely random selection and 3 for selection from Solomon benchmark
%selection 
% collection_type is drawn only from types present in Producers.type
% (excluding depot type 0)

Receivers.coords          = zeros(2,n_new);
Receivers.time_windows    = zeros(n_new,2);
Receivers.collection_type = zeros(n_new,1);

existingCities = Producers.coords;
producer_types = Producers.type;
existing       = existingCities';

hold(fig.CurrentAxes,'on');

%% Available type pool from producers (exclude depot type 0)
available_types = unique(producer_types(producer_types > 0));
n_avail         = numel(available_types);

switch method

%% METHOD 1 - CLICK
case 1
    for k = 1:n_new
        title(['Define receiver r_' num2str(k)]);
        good_point = 0;
        while good_point == 0
            [x,y] = ginput(1); good_point = 1;
            if ~(x >= env_bounds(1) && x <= env_bounds(2) && ...
                 y >= env_bounds(3) && y <= env_bounds(4))
                good_point = 0; uiwait(msgbox('Outside bounds.'));
            elseif ismembertol([x y], existing, 1e-6, 'ByRows', true)
                good_point = 0; uiwait(msgbox('Duplicate point.'));
            end
        end
        figure(fig)
        plot(x,y,'Marker','.','Color','k','MarkerSize',2)
        Receivers.coords(:,k) = [x;y];
        existing = [existing; x y]; 
        a = randi([0 80]); b = a + randi([10 40]);
        Receivers.time_windows(k,:) = [a b];
        Receivers.collection_type(k) = available_types(randi(n_avail));
    end
    title('Receivers (Click)');

%% METHOD 2 - RANDOM
case 2
    for k = 1:n_new
        unique_point = 0;
        while unique_point == 0
            x = env_bounds(1) + rand*(env_bounds(2)-env_bounds(1));
            y = env_bounds(3) + rand*(env_bounds(4)-env_bounds(3));
            if ~ismembertol([x y], existing, 1e-6, 'ByRows', true)
                unique_point = 1;
            end
        end
        Receivers.coords(:,k) = [x;y];
        existing = [existing; x y]; %#ok<AGROW>
        a = randi([0 80]); b = a + randi([10 40]);
        Receivers.time_windows(k,:) = [a b];
        Receivers.collection_type(k) = available_types(randi(n_avail));
    end
    title('Receivers (Random)');

%% METHOD 3 - SAME DATASET
case 3
    if nargin < 7 || isempty(dataset_name), error('Dataset name required.'); end
    data = load(mat_filename);
    if ~isfield(data,dataset_name), error('Dataset not found.'); end
    selected_dataset = data.(dataset_name);
    coords_all = selected_dataset(:,2:3);
    coords_all = setdiff(coords_all, existing, 'rows');
    if size(coords_all,1) < n_new, error('Not enough remaining dataset points.'); end
    idx        = randperm(size(coords_all,1), n_new);
    coords_new = coords_all(idx,:);
    tw_new = zeros(n_new,2);
    for i = 1:n_new
        row_idx = find(ismember(selected_dataset(:,2:3), coords_new(i,:), 'rows'), 1);
        tw_new(i,:) = selected_dataset(row_idx,5:6);
    end
    Receivers.coords       = coords_new';
    Receivers.time_windows = tw_new;
    Receivers.collection_type = available_types(randi(n_avail, n_new, 1));
    combined   = [existingCities coords_new'];
    max_x = max(combined(1,:)); max_y = max(combined(2,:));
    env_bounds = [0 max_x+10 0 max_y+10];
    xlim(env_bounds(1:2)); ylim(env_bounds(3:4));
    title(['Receivers Dataset: ' dataset_name]);

otherwise
    error('Method must be 1,2,3');
end

Receivers.time_windows(:,2) = Receivers.time_windows(:,2) * 25;

% Assign collection types from non-depot producers only (exclude index 1
% whose type = 0 / depot).  Cycling through indices 2..D guarantees every
% receiver gets a valid type that at least one producer can supply.
non_depot_types = Producers.type(2:end);   % exclude depot (type=0)
idx = mod((1:n_new) - 1, numel(non_depot_types)) + 1;
Receivers.collection_type = non_depot_types(idx);
%% Plot receiver markers
for r = 1:n_new
    xr = Receivers.coords(1,r);
    yr = Receivers.coords(2,r);
    plot(xr, yr, 's', ...
        'MarkerSize',      10, ...
        'LineWidth',       2, ...
        'Color',           [0.7 0.1 0.1], ...
        'MarkerFaceColor', [1.0 0.5 0.5]);
end

%% Dynamic label offset (same formula as generate_distribuitors)
ax      = fig.CurrentAxes;
x_range = diff(ax.XLim);
y_range = diff(ax.YLim);
offset  = max(x_range, y_range) * 0.022;

%% Labels
for r = 1:n_new
    xr = Receivers.coords(1,r);
    yr = Receivers.coords(2,r);
    e  = Receivers.time_windows(r,1);
    l  = Receivers.time_windows(r,2);
    label = sprintf('r%d  Need=%d\n[%g, %g]', r, Receivers.collection_type(r), e, l);
    text(xr + offset, yr + offset, label, ...
        'FontSize',          14, ...
        'FontWeight',        'bold', ...
        'BackgroundColor',   [1 1 1], ...
        'EdgeColor',         [0.55 0.55 0.55], ...
        'Margin',            3, ...
        'HorizontalAlignment','left');
end

end