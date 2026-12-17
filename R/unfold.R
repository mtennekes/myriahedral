# Step 4: unfold the tree of faces in the plane

unfold_tree = function(V, F, D, keep, root, angle = 0) {
	nf = nrow(F)
	Dk = D[keep, ]
	adj = split(c(seq_len(nrow(Dk)), seq_len(nrow(Dk))), c(Dk$f1, Dk$f2))

	P = vector("list", nf) # 3 x 2 matrices: 2d coordinates of face vertices

	# root: local east/north frame in the face plane
	vr = V[F[root, ], ]
	n = normalize(cross3(vr[2, ] - vr[1, ], vr[3, ] - vr[1, ]))
	east = cross3(c(0, 0, 1), n)
	east = if (sqrt(sum(east^2)) < 1e-9) c(1, 0, 0) else normalize(east)
	north = cross3(n, east)
	# rotation of the net (counterclockwise)
	a = angle * pi / 180
	x_axis = cos(a) * east - sin(a) * north
	y_axis = sin(a) * east + cos(a) * north
	P[[root]] = cbind(vr %*% x_axis, vr %*% y_axis)

	parent = integer(nf)
	parent[root] = NA
	queue = root
	visited = logical(nf)
	visited[root] = TRUE
	while (length(queue)) {
		f = queue[1]
		queue = queue[-1]
		for (k in adj[[as.character(f)]]) {
			g = if (Dk$f1[k] == f) Dk$f2[k] else Dk$f1[k]
			if (visited[g]) next
			va = Dk$v1[k]; vb = Dk$v2[k]
			vc = setdiff(F[g, ], c(va, vb))
			pf = P[[f]]
			pa = pf[F[f, ] == va, ]
			pb = pf[F[f, ] == vb, ]
			pf3 = pf[!(F[f, ] %in% c(va, vb)), ]

			L = sqrt(sum((pb - pa)^2))
			u = (pb - pa) / L
			ru = c(-u[2], u[1])
			ac = V[vc, ] - V[va, ]
			along = sum(ac * (V[vb, ] - V[va, ])) / L
			perp = sqrt(max(0, sum(ac^2) - along^2))
			s = sign(u[1] * (pf3[2] - pa[2]) - u[2] * (pf3[1] - pa[1]))
			pc = pa + along * u - s * perp * ru

			pg = matrix(0, 3, 2)
			pg[F[g, ] == va, ] = pa
			pg[F[g, ] == vb, ] = pb
			pg[F[g, ] == vc, ] = pc
			P[[g]] = pg

			parent[g] = f
			visited[g] = TRUE
			queue = c(queue, g)
		}
	}

	# per face: 2d = A %*% (p * d / (n . p))
	tf = lapply(seq_len(nf), function(f) {
		M = t(V[F[f, ], ]) # columns: vertices
		n = normalize(cross3(M[, 2] - M[, 1], M[, 3] - M[, 1]))
		list(A = t(P[[f]]) %*% solve(M), n = n, d = sum(n * M[, 1]))
	})
	list(P = P, tf = tf, parent = parent)
}
