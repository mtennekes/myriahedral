# Step 1: the mesh: a subdivided icosahedron on the unit sphere

solid_icosahedron = function() {
	t = (1 + sqrt(5)) / 2
	V = rbind(c(-1, t, 0), c(1, t, 0), c(-1, -t, 0), c(1, -t, 0),
			  c(0, -1, t), c(0, 1, t), c(0, -1, -t), c(0, 1, -t),
			  c(t, 0, -1), c(t, 0, 1), c(-t, 0, -1), c(-t, 0, 1))
	V = V / sqrt(rowSums(V^2))
	F = rbind(c(1, 12, 6), c(1, 6, 2), c(1, 2, 8), c(1, 8, 11), c(1, 11, 12),
			  c(2, 6, 10), c(6, 12, 5), c(12, 11, 3), c(11, 8, 7), c(8, 2, 9),
			  c(4, 10, 5), c(4, 5, 3), c(4, 3, 7), c(4, 7, 9), c(4, 9, 10),
			  c(5, 10, 6), c(3, 5, 12), c(7, 3, 11), c(9, 7, 8), c(10, 9, 2))
	orient_faces(list(V = V, F = F))
}

solid_octahedron = function() {
	V = rbind(c(1, 0, 0), c(-1, 0, 0), c(0, 1, 0), c(0, -1, 0), c(0, 0, 1), c(0, 0, -1))
	F = rbind(c(1, 3, 5), c(3, 2, 5), c(2, 4, 5), c(4, 1, 5), c(3, 1, 6), c(2, 3, 6), c(4, 2, 6), c(1, 4, 6))
	orient_faces(list(V = V, F = F))
}

solid_tetrahedron = function() {
	V = rbind(c(1, 1, 1), c(1, -1, -1), c(-1, 1, -1), c(-1, -1, 1)) / sqrt(3)
	F = rbind(c(1, 2, 3), c(1, 3, 4), c(1, 4, 2), c(2, 4, 3))
	orient_faces(list(V = V, F = F))
}

# dual polyhedron (octahedron -> cube, icosahedron -> dodecahedron): one vertex per
# face, one face per vertex. The faces are split into triangles (fan); the
# diagonals are stored in 'internal' (vertex pairs), so they are never cut.
solid_dual = function(m) {
	V = m$V; F = m$F
	C = (V[F[, 1], ] + V[F[, 2], ] + V[F[, 3], ])
	C = C / sqrt(rowSums(C^2))
	tri = list()
	internal = list()
	for (v in seq_len(nrow(V))) {
		fs = which(rowSums(F == v) > 0)
		p = V[v, ]
		e1 = cross3(p, if (abs(p[3]) < 0.9) c(0, 0, 1) else c(1, 0, 0))
		e1 = normalize(e1)
		e2 = cross3(p, e1)
		ang = atan2(C[fs, , drop = FALSE] %*% e2, C[fs, , drop = FALSE] %*% e1)
		ring = fs[order(ang)]
		k = length(ring)
		for (j in 2:(k - 1)) tri[[length(tri) + 1]] = c(ring[1], ring[j], ring[j + 1])
		if (k > 3) for (j in 3:(k - 1)) internal[[length(internal) + 1]] = c(ring[1], ring[j])
	}
	m2 = orient_faces(list(V = C, F = do.call(rbind, tri)))
	m2$internal = if (length(internal)) do.call(rbind, internal) else NULL
	m2
}

# make sure all faces are counter-clockwise seen from outside
orient_faces = function(m) {
	V = m$V; F = m$F
	a = V[F[, 1], ]; b = V[F[, 2], ]; c = V[F[, 3], ]
	ab = b - a; ac = c - a
	nrm = cbind(ab[, 2] * ac[, 3] - ab[, 3] * ac[, 2],
				ab[, 3] * ac[, 1] - ab[, 1] * ac[, 3],
				ab[, 1] * ac[, 2] - ab[, 2] * ac[, 1])
	flip = rowSums(nrm * a) < 0
	F[flip, 2:3] = F[flip, 3:2]
	m$F = F
	m
}

mesh_subdivide = function(m) {
	V = m$V; F = m$F
	nv = nrow(V); nf = nrow(F)
	a = F[, 1]; b = F[, 2]; c = F[, 3]
	e = rbind(cbind(a, b), cbind(b, c), cbind(c, a))
	lo = pmin(e[, 1], e[, 2]); hi = pmax(e[, 1], e[, 2])
	key = lo * (nv + 1) + hi
	uk = unique(key)
	ui = match(uk, key)
	M = V[lo[ui], , drop = FALSE] + V[hi[ui], , drop = FALSE]
	M = M / sqrt(rowSums(M^2))
	mid = nv + match(key, uk)
	ab = mid[1:nf]; bc = mid[nf + 1:nf]; ca = mid[2 * nf + 1:nf]
	F2 = rbind(cbind(a, ab, ca), cbind(b, bc, ab), cbind(c, ca, bc), cbind(ab, bc, ca))
	# after subdivision, the original faces are no longer planar: no internal edges
	list(V = rbind(V, M), F = unname(F2), internal = NULL)
}

# rotate mesh such that the north pole of the mesh moves to (lon, lat), and
# then spin it around that axis
mesh_rotate = function(m, rot) {
	if (all(rot == 0)) return(m)
	rx = function(a) matrix(c(1, 0, 0, 0, cos(a), sin(a), 0, -sin(a), cos(a)), 3)
	ry = function(a) matrix(c(cos(a), 0, -sin(a), 0, 1, 0, sin(a), 0, cos(a)), 3)
	rz = function(a) matrix(c(cos(a), sin(a), 0, -sin(a), cos(a), 0, 0, 0, 1), 3)
	r = rot * pi / 180
	R = rz(r[1]) %*% ry(r[2]) %*% rx(r[3])
	m$V = m$V %*% t(R)
	m
}

# dual graph: one row per mesh edge, with the two faces that share it
mesh_dual = function(F) {
	nf = nrow(F)
	e = rbind(F[, 1:2], F[, 2:3], F[, c(3, 1)])
	fid = rep(seq_len(nf), 3)
	lo = pmin(e[, 1], e[, 2]); hi = pmax(e[, 1], e[, 2])
	key = lo * (max(F) + 1) + hi
	o = order(key)
	i1 = o[seq(1, length(o), by = 2)]
	i2 = o[seq(2, length(o), by = 2)]
	stopifnot(all(key[i1] == key[i2]))
	data.frame(f1 = fid[i1], f2 = fid[i2], v1 = lo[i1], v2 = hi[i1])
}
