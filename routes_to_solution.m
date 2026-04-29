function [x_mat, d_mat, v_vec] = routes_to_solution(routes, K, nNodes, ...
                                                     w, e, l)
% Convert cell-array routes to the x/d/v matrices expected by the rest
% of the pipeline (decode_routes_from_x, plot_route_single, etc.)

    x_mat = zeros(nNodes, nNodes, K);
    d_mat = zeros(nNodes, K);
    v_vec = zeros(K, 1);

    for k = 1:K
        r = routes{k};

        if numel(r) <= 2
            continue;   % unused vehicle
        end

        v_vec(k) = 1;

        % Build x matrix
        for s = 1:numel(r)-1
            i = r(s);
            j = r(s+1);
            x_mat(i,j,k) = 1;
        end

        % Compute arrival times along route
        time_k = 0;
        for s = 1:numel(r)
            node = r(s);
            if s > 1
                prev = r(s-1);
                time_k = time_k + w(prev, node);
                if node ~= 1 && time_k < e(node)
                    time_k = e(node);   % wait for window to open
                end
            end
            d_mat(node, k) = time_k;
        end
    end
end