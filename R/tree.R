# Steps 2 and 3: edge weights and the cut tree

# weight per mesh edge: fraction of the edge inside 'keep' (e.g. land) plus a
# bonus that decays with the distance to 'keep', so that cuts run as far away
# from 'keep' as possible
edge_weights = function(V, D, keep, k = 5, decay = 1500e3) {
	t = (seq_len(k) - 0.5) / k
	P = do.call(rbind, lapply(t, function(ti) (1 - ti) * V[D$v1, ] + ti * V[D$v2, ]))
	ll = xyz2ll(P)
	pts = s2::s2_lnglat(ll[, 1], ll[, 2])
	inside = lengths(s2::s2_intersects_matrix(pts, keep)) > 0

	# distance to the boundary of 'keep' (e.g. the coast line)
	# (small islands can collapse to points or lines when simplified: keep the polygons only)
	simple = s2::s2_rebuild(s2::s2_simplify(keep, tolerance = 20e3), options = s2::s2_options(dimensions = "polygon"))
	keep_border = s2::s2_boundary(simple)
	dst = s2::s2_distance(pts, keep_border)

	# inside: the deeper inside, the less likely to be cut (so that the
	# unavoidable slits inside 'keep' stay short and near the border);
	# outside: the farther away, the more likely to be cut
	score = ifelse(inside, 1 + (1 - exp(-dst / decay)), 0.5 * exp(-dst / decay))
	rowMeans(matrix(score, ncol = k))
}

# fraction of each mesh edge that lies inside 'area' (an s2 geography)
edge_fraction = function(V, D, area, k = 5) {
	t = (seq_len(k) - 0.5) / k
	P = do.call(rbind, lapply(t, function(ti) (1 - ti) * V[D$v1, ] + ti * V[D$v2, ]))
	ll = xyz2ll(P)
	inside = lengths(s2::s2_intersects_matrix(s2::s2_lnglat(ll[, 1], ll[, 2]), area)) > 0
	rowMeans(matrix(inside, ncol = k))
}

# maximum spanning tree (Kruskal) of the dual graph: edges in the tree are kept
# (folds), the other edges are cut
max_spanning_tree = function(n, f1, f2, w) {
	o = order(w, decreasing = TRUE)
	parent = seq_len(n)
	find = function(i) {
		while (parent[i] != i) {
			parent[i] <<- parent[parent[i]]
			i = parent[i]
		}
		i
	}
	keep = logical(length(w))
	cnt = 0L
	for (k in o) {
		a = find(f1[k]); b = find(f2[k])
		if (a != b) {
			parent[a] = b
			keep[k] = TRUE
			cnt = cnt + 1L
			if (cnt == n - 1L) break
		}
	}
	keep
}
