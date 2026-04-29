function fig = plot_route_single(solution, Producers, Receivers, k, fig)
% plot_route_single  Plot the route of a single vehicle k on figure fig.
%
% Arrow size scales with segment length:
%   - short segments  -> small arrow
%   - long segments   -> arrow capped at a max size
% Depot arcs are drawn in black; all other arcs use the vehicle colour.
 
D      = size(Producers.coords, 2);
coords = [Producers.coords, Receivers.coords];
colors = lines(size(solution.x, 3));
 
% Arrow scaling parameters
arrow_fraction = 0.25;   % arrow is this fraction of the segment length
arrow_min      = 3;      % minimum arrow length (avoids invisible arrows)
arrow_max      = 18;     % maximum arrow length (avoids oversized arrows)
arrow_width    = 2;
arrow_head     = 3;
 
figure(fig);
hold on;
grid on;
axis equal;
 
x_ij = round(solution.x(:,:,k));
 
if sum(x_ij(:)) == 0
    title(sprintf('Vehicle %d — UNUSED', k));
    return;
end
 
i = 1;   % start at depot
 
while true
 
    j = find(x_ij(i,:) == 1);
    if isempty(j), break; end
    j = j(1);
 
    x1 = coords(1,i);  y1 = coords(2,i);
    x2 = coords(1,j);  y2 = coords(2,j);
 
    if i == 1 || j == 1
        seg_color = [0 0 0];
    else
        seg_color = colors(k,:);
    end
 
    plot([x1 x2], [y1 y2], 'Color', seg_color, 'LineWidth', 2.5);
 
    dx = x2 - x1;
    dy = y2 - y1;
    L  = sqrt(dx^2 + dy^2);
 
    if L > 0
        ux = dx/L;
        uy = dy/L;
 
        % Scale arrow to segment, clamped between min and max
        alen = min(arrow_max, max(arrow_min, arrow_fraction * L));
 
        mx = (x1+x2)/2;
        my = (y1+y2)/2;
 
        quiver(mx - ux*alen/2, my - uy*alen/2, ...
               ux*alen,        uy*alen, ...
               0, 'Color', seg_color, 'LineWidth', arrow_width, ...
               'MaxHeadSize', arrow_head);
    end
 
    i = j;
    if i == 1, break; end
end
 
hold off;
 
end