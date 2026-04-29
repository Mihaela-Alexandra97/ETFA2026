function [D,T, fig] = createGraph(nodes,fig,velocity)


% INPUT:
%   nodes  -> n x 2 matrix of coordinates [x y] for the cement plant
%   producers and receivers

% OUTPUT:
%   D      -> n x n adjacency (distance) matrix
%   fig    -> figure handle


n = size(nodes,1);

% initialize adjacency matrix
D = zeros(n,n);

% compute Euclidean distances
for i = 1:n
    for j = 1:n
        if i ~= j
            D(i,j) = sqrt( (nodes(i,1) - nodes(j,1))^2 + ...
                           (nodes(i,2) - nodes(j,2))^2 );
            T(i,j) = sqrt( (nodes(i,1) - nodes(j,1))^2 + ...
                           (nodes(i,2) - nodes(j,2))^2 )/velocity;
        end
    end
end

% plot graph
figure(fig);
hold on
grid on
axis equal

% plot edges
for i = 1:n
    for j = i+1:n
        plot([nodes(i,1) nodes(j,1)], ...
             [nodes(i,2) nodes(j,2)], ...
             'c:');
    end
end


title('Complete Graph Representation')
xlabel('X')
ylabel('Y')

hold off

end