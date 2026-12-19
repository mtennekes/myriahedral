# Relaxed healing: the healed slits are glued (the two sides of each healed cut
# edge are joined), and the net is relaxed, so that the angle that is missing at
# the vertices is spread over the surrounding faces. The faces are deformed as
# little as possible: as-rigid-as-possible (ARAP) flattening (Liu et al., 2008),
# with the rigidly unfolded faces as reference shapes.

# F: faces; P: rigidly unfolded faces (list of 3 x 2 matrices); D: mesh edges
# (dual); join: ids of the edges of which the two sides are joined (the kept
# edges and the healed cut edges); root: the face that is kept in place.
# Returns the relaxed faces (list of 3 x 2 matrices).
relax_net = function(F, P, D, join, root, iter = 50) {
	nf = nrow(F)
	# corners (face f, position k) have id (k - 1) * nf + f
	cid = function(f, v) {
		k = ifelse(F[cbind(f, 1)] == v, 1L, ifelse(F[cbind(f, 2)] == v, 2L, 3L))
		(k - 1L) * nf + f
	}
	a = c(cid(D$f1[join], D$v1[join]), cid(D$f1[join], D$v2[join]))
	b = c(cid(D$f2[join], D$v1[join]), cid(D$f2[join], D$v2[join]))
	node = components(3L * nf, a, b)
	nv = max(node)

	# reference shapes
	X = cbind(as.vector(t(vapply(P, function(p) p[, 1], numeric(3)))),
			  as.vector(t(vapply(P, function(p) p[, 2], numeric(3)))))
	# edges per face: corner i to corner j, opposite corner o
	ci = c(seq_len(nf), nf + seq_len(nf), 2L * nf + seq_len(nf))
	cj = c(nf + seq_len(nf), 2L * nf + seq_len(nf), seq_len(nf))
	co = c(2L * nf + seq_len(nf), seq_len(nf), nf + seq_len(nf))
	ex = X[ci, ] - X[cj, ]
	# cotangent weights
	p = X[ci, ] - X[co, ]; q = X[cj, ] - X[co, ]
	w = 0.5 * rowSums(p * q) / abs(p[, 1] * q[, 2] - p[, 2] * q[, 1])
	w = pmax(w, 1e-6)
	i = node[ci]; j = node[cj]

	# pin the corners of the root face
	pin = node[c(root, nf + root, 2L * nf + root)]
	wp = 1e3 * max(w)
	L = Matrix::sparseMatrix(i = c(i, j, i, j, pin), j = c(i, j, j, i, pin),
							 x = c(w, w, -w, -w, rep(wp, 3)), dims = c(nv, nv))
	ch = Matrix::Cholesky(L)
	target = X[c(root, nf + root, 2L * nf + root), ]

	# start: the average of the corners that are joined
	U = rowsum(X, node) / as.vector(table(node))
	fid = rep(seq_len(nf), 3)
	for (it in seq_len(iter)) {
		# local step: the best rotation per face
		eu = U[i, ] - U[j, ]
		S = rowsum(cbind(w * eu[, 1] * ex[, 1], w * eu[, 1] * ex[, 2], w * eu[, 2] * ex[, 1], w * eu[, 2] * ex[, 2]), fid)
		theta = atan2(S[, 3] - S[, 2], S[, 1] + S[, 4])[fid]
		r = cbind(cos(theta) * ex[, 1] - sin(theta) * ex[, 2], sin(theta) * ex[, 1] + cos(theta) * ex[, 2]) * w
		# global step: the positions
		rhs = rowsum(rbind(r, -r), c(i, j), reorder = TRUE)
		B = matrix(0, nv, 2)
		B[as.integer(rownames(rhs)), ] = rhs
		B[pin, ] = B[pin, ] + wp * target
		U = as.matrix(Matrix::solve(ch, B))
	}
	Uc = U[node, ]
	lapply(seq_len(nf), function(f) Uc[c(f, nf + f, 2L * nf + f), , drop = FALSE])
}

# connected components of a graph with n nodes and edges a - b (node labels 1..k)
components = function(n, a, b) {
	lab = seq_len(n)
	repeat {
		m = pmin(lab[a], lab[b])
		idx = c(a, b); val = c(m, m)
		o = order(idx, val)
		first = !duplicated(idx[o])
		new = lab
		new[idx[o][first]] = pmin(lab[idx[o][first]], val[o][first])
		new = new[new]
		if (identical(new, lab)) break
		lab = new
	}
	match(lab, unique(lab))
}

# per face: the displacement of the corners from the rigid face P to the relaxed face Q (D, 2 x 3),
# and the matrix B that gives the barycentric coordinates of a point on the face plane (B %*% p).
# The displacement of a point p on the face is D %*% B %*% p. Corners that are shared by faces have
# the same displacement, so during the unfolding (see relax_at), the faces stay connected.
relax_disp = function(V, F, P, Q) {
	lapply(seq_along(P), function(f) list(D = t(Q[[f]] - P[[f]]), B = solve(t(V[F[f, ], ]))))
}

# face transformations (see unfold_tree): 2d = A %*% (p * d / (n . p))
face_tf = function(V, F, P) {
	lapply(seq_len(nrow(F)), function(f) {
		M = t(V[F[f, ], ])
		n = normalize(cross3(M[, 2] - M[, 1], M[, 3] - M[, 1]))
		list(A = t(P[[f]]) %*% solve(M), n = n, d = sum(n * M[, 1]))
	})
}
