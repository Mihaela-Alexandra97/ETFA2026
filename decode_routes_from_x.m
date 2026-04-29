function routes = decode_routes_from_x(x, Producers, Receivers, tol)
% routes = decode_routes_from_x(x, Producers, Receivers, tol)
% x is nNodes(producers+receivers) x nNodes(producers+receivers) x K (number of vehicles)
% returns routes as cell array; each route is a vector of node indices in visiting order

if nargin < 4, tol = 0.5; end

D = size(Producers.coords,2);     % includes depot at index 1
R = size(Receivers.coords,2);
nNodes = D + R;
K = size(x,3);

routes = cell(K,1);

for k = 1:K
    Xk = x(:,:,k);

    % if vehicle unused (no outgoing from depot), skip
    if sum(Xk(1,:) > tol) == 0
        routes{k} = [];
        continue;
    end

    route = 1;       % start at depot
    cur = 1;

    % follow outgoing arcs until we return to depot or get stuck
    for step = 1:(nNodes+2)   
        nxt = find(Xk(cur,:) > tol);

        if isempty(nxt)
            break; 
        end

        % if multiple outgoing arcs, pick the strongest (shouldn't happen if solution is clean)
        if numel(nxt) > 1
            [~,idx] = max(Xk(cur,nxt));
            nxt = nxt(idx);
        end

        route(end+1) = nxt; 
        cur = nxt;

        if cur == 1
            break; % returned to depot
        end
    end

    routes{k} = route;
end

%% 
fprintf('\n= Decoded Routes =\n');
for k = 1:K
    r = routes{k};
    if isempty(r)
        fprintf('Vehicle %d: UNUSED\n', k);
        continue;
    end

    fprintf('Vehicle %d: ', k);
    for idx = 1:numel(r)
        node = r(idx);

        if node == 1
            s = 'Depot';
        elseif node >= 2 && node <= D
            p = node - 1;
            t = Producers.type(node);
            s = sprintf('P%d(Type%d)', p, t);
        else
            rr = node - D;
            t = Receivers.collection_type(rr);
            s = sprintf('R%d(Need%d)', rr, t);
        end

        if idx < numel(r)
            fprintf('%s -> ', s);
        else
            fprintf('%s', s);
        end
    end
    fprintf('\n');
end
fprintf('\n\n');

end