function [Producers, fig, env_bounds, dataset_name] = ...
    generate_distribuitors(n_prod, env_bounds, method, mat_filename)
%[Producers, fig, env_bounds, dataset_name] = ...
   % generate_distribuitors(n_prod, env_bounds, method, mat_filename)
    %function to generate locations from which items are picked up 
%Method has the following values 1-for selection with mouse, 2-for
%completely random selection and 3 for selection from Solomon benchmark
%selection 
dataset_name = [];
Producers.coords       = zeros(2,n_prod);
Producers.time_windows = zeros(n_prod,2);
Producers.type         = zeros(n_prod,1);
Producers.dataset_name = [];

fig = figure;
hold on; grid on; axis equal;

switch method

%% Method1 -select with click
case 1
    xlim(env_bounds(1:2)); ylim(env_bounds(3:4));
    for i = 1:n_prod
        title(['Define producer p_' num2str(i)]);
        good_point = 0;
        while good_point == 0
            [x,y] = ginput(1); good_point = 1;
            
            if ~(x >= env_bounds(1) && x <= env_bounds(2) && ...
                 y >= env_bounds(3) && y <= env_bounds(4))
                good_point = 0; uiwait(msgbox('Outside bounds.'));
            elseif i>1 && any(all(abs(Producers.coords(:,1:i-1)' - [x y])<1e-6,2))
                good_point = 0; uiwait(msgbox('Duplicate.'));
            end
        end
        figure(fig)
        plot(x,y,'Marker','.','Color','k','MarkerSize',6)
        Producers.coords(:,i) = [x;y];
        a = randi([0 80]); b = a + randi([10 40]);
        Producers.time_windows(i,:) = [a b];
        Producers.type(i) = randi(4);
    end
    title('Producers (Click)');

%% METHOD 2 - RANDOM
case 2
    xlim(env_bounds(1:2)); ylim(env_bounds(3:4));
    for i = 1:n_prod
        unique_point = 0;
        while unique_point == 0
            x = env_bounds(1) + rand*(env_bounds(2)-env_bounds(1));
            y = env_bounds(3) + rand*(env_bounds(4)-env_bounds(3));
            if i==1 || ~any(all(abs(Producers.coords(:,1:i-1)' - [x y])<1e-6,2))
                unique_point = 1;
            end
        end
        Producers.coords(:,i) = [x;y];
        a = randi([0 80]); b = a + randi([10 40]);
        Producers.time_windows(i,:) = [a b];
        Producers.type(i) = randi(4);
    end
    title('Producers (Random)');

%% METHOD 3 - DATASET
case 3
    if nargin < 4, error('MAT filename required.'); end
    data = load(mat_filename);
    vars = fieldnames(data);
    idx_dataset  = randi(length(vars));
    dataset_name = vars{idx_dataset};
    Producers.dataset_name = dataset_name;
    selected_dataset = data.(dataset_name);
    idx  = randperm(size(selected_dataset,1), n_prod);
    rows = selected_dataset(idx,:);
    coords = rows(:,2:3); tw = rows(:,5:6);
    [coords, unique_idx] = unique(coords,'rows','stable');
    tw = tw(unique_idx,:);
    if size(coords,1) < n_prod, error('Not enough unique producers.'); end
    coords = coords(1:n_prod,:); tw = tw(1:n_prod,:);
    Producers.coords       = coords';
    Producers.time_windows = tw;
    Producers.type         = randi(4,n_prod,1);
    max_x = max(coords(:,1)); max_y = max(coords(:,2));
    env_bounds = [0 max_x+10 0 max_y+10];
    xlim(env_bounds(1:2)); ylim(env_bounds(3:4));
    title(['Producers Dataset: ' dataset_name]);

otherwise
    error('Method must be 1,2,3');
end

%% Fix depot
Producers.time_windows(:,2) = Producers.time_windows(:,2)*25;
Producers.time_windows(1,:) = [0 10000];
Producers.type(1) = 0;

%% Dynamic label offset (~2% of the larger axis span)
ax      = gca;
x_range = diff(ax.XLim);
y_range = diff(ax.YLim);
offset  = max(x_range, y_range) * 0.022;

%% Plot markers + labels
for i = 1:n_prod
    xp = Producers.coords(1,i);
    yp = Producers.coords(2,i);
    e  = Producers.time_windows(i,1);
    l  = Producers.time_windows(i,2);

    if i == 1
        % Depot — large filled square, black border, gold fill
        plot(xp, yp, 's', ...
            'MarkerSize',      14, ...
            'LineWidth',       2.5, ...
            'Color',           [0 0 0], ...
            'MarkerFaceColor', [0.95 0.75 0.1]);
        label = sprintf('Depot\n[%g, %g]', e, l);
    else
        % Producer — filled circle, blue
        plot(xp, yp, 'o', ...
            'MarkerSize',      10, ...
            'LineWidth',       2, ...
            'Color',           [0.1 0.3 0.7], ...
            'MarkerFaceColor', [0.4 0.6 1.0]);
        label = sprintf('p%d  produces type=%d\n[%g, %g]', i-1, Producers.type(i), e, l);
    end

    text(xp + offset, yp + offset, label, ...
        'FontSize',          14, ...
        'FontWeight',        'bold', ...
        'BackgroundColor',   [1 1 1], ...
        'EdgeColor',         [0.55 0.55 0.55], ...
        'Margin',            3, ...
        'HorizontalAlignment','left');
end

xlabel('X', 'FontSize', 11);
ylabel('Y', 'FontSize', 11);
title('Factories and suppliers locations', 'FontSize', 14, 'FontWeight', 'bold');

end