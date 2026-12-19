#' Plot a myriahedral net while it is unfolded
#'
#' Shows how the polyhedron, with the earth projected on its faces, is unfolded
#' in the plane. The faces are rotated around the edges that connect them to
#' their parent in the tree (the edges that are not cut), starting from the
#' polyhedron (`t = 0`) and ending with the flat net (`t = 1`).
#'
#' The polyhedron is viewed from a direction that is tilted from the center face
#' (see the `center` argument of [mh_net()]). During the unfolding, the view
#' turns toward the center face, so that the flat net is seen from above, with
#' the center face north up. With `t = 0`, use `tilt = 0` to view the
#' polyhedron from the center face, and `tilt = 180` to view it from the
#' opposite side. The gaps of filled slits (`heal_method = "fill"`) are not
#' drawn, so these slits remain visible. In a relaxed net (the default), the faces are deformed
#' gradually, so that the glued slits close at the end of the unfolding.
#'
#' @param net A myriahedral net, see [mh_net()].
#' @param t Stage of the unfolding: from `0` (the polyhedron) to `1` (the net).
#' @param tilt Tilt (in degrees) of the view at `t = 0`.
#' @param land Land polygons, by default [mh_land].
#' @param col_land,col_ocean Colors of land and ocean (the faces).
#' @param col_land_inside,col_ocean_inside Colors of land and ocean on the
#'   inside of the faces, which are seen (mirrored) while the faces are turned
#'   away from the viewer. By default, darker versions of `col_land` and
#'   `col_ocean`.
#' @param col_edges Color of the edges of the faces. Use `NA` to omit them.
#' @param col_cuts Color of the edges that are cut. By default (`NA`), these are
#'   drawn like the other edges.
#' @param main Title.
#' @return `NULL` (invisibly). Called for its side effect: a plot.
#' @example examples/mh_plot_fold.R
#' @export
mh_plot_fold = function(net, t = 0.5, tilt = 50, land = NULL, col_land = "#F5EAC8", col_ocean = "#4A84B8",
						col_land_inside = darken(col_land), col_ocean_inside = darken(col_ocean),
						col_edges = "grey30", col_cuts = NA, main = NULL) {
	if (!inherits(net, "mh_net")) stop("net should be an mh_net object (see mh_net)", call. = FALSE)
	stopifnot(length(t) == 1, t >= 0, t <= 1)
	if (is.null(land)) land = myriahedral::mh_land
	V = net$V; F = net$F; nf = nrow(F)

	fr = fold_frame(net, t, tilt)
	T = fr$T; dst = fr$dst; nrm = fr$nrm
	right = fr$right; up = fr$up; cam = fr$cam

	tr = function(X, f) {
		Y = cbind(X, 1) %*% t(T[[f]])
		relax_xy(cbind(Y[, 1:3, drop = FALSE] %*% right, Y[, 1:3, drop = FALSE] %*% up, Y[, 1:3, drop = FALSE] %*% cam), X, net, f, t)
	}

	# land pieces per face, on the face planes
	pieces = land_per_face(land, net)

	fv = lapply(seq_len(nf), function(f) tr(V[F[f, ], ], f))
	depth = vapply(fv, function(p) mean(p[, 3]), numeric(1))
	# faces whose outside is turned away from the viewer show their inside
	inside = vapply(seq_len(nf), function(f) sum((T[[f]][1:3, 1:3] %*% nrm[f, ]) * cam) < 0, logical(1))
	all = do.call(rbind, fv)

	internal = net$mesh$internal
	nv = nrow(V) + 1
	ekey = function(a, b) pmin(a, b) * nv + pmax(a, b)
	cut_keys = ekey(net$D$v1[!net$kept], net$D$v2[!net$kept])
	is_internal = function(a, b) !is.null(internal) && any((internal[, 1] == a & internal[, 2] == b) | (internal[, 1] == b & internal[, 2] == a))

	oldpar = graphics::par(mar = c(0, 0, if (is.null(main)) 0 else 2, 0))
	on.exit(graphics::par(oldpar))
	graphics::plot.new()
	graphics::plot.window(range(all[, 1]), range(all[, 2]), asp = 1)
	if (!is.null(main)) graphics::title(main)
	for (f in order(depth)) {
		co = if (inside[f]) col_ocean_inside else col_ocean
		cl = if (inside[f]) col_land_inside else col_land
		graphics::polygon(fv[[f]][, 1], fv[[f]][, 2], col = co, border = co, lwd = 0.5)
		for (r in pieces[[f]]) {
			X = ll2xyz(r[, 1], r[, 2])
			X = X * (dst[f] / as.vector(X %*% nrm[f, ]))
			p = tr(X, f)
			graphics::polypath(p[, 1], p[, 2], col = cl, border = NA)
		}
		for (j in 1:3) {
			a = F[f, j]; b = F[f, j %% 3 + 1]
			xy = fv[[f]][c(j, j %% 3 + 1), , drop = FALSE]
			if (!is.na(col_cuts) && ekey(a, b) %in% cut_keys) {
				graphics::lines(xy[, 1], xy[, 2], col = col_cuts, lwd = 1.5)
			} else if (!is.na(col_edges) && !is_internal(a, b)) {
				graphics::lines(xy[, 1], xy[, 2], col = col_edges, lwd = 0.5)
			}
		}
	}
	invisible()
}

# relaxed nets (see relax_net): the deformation of face f at stage t of the
# unfolding, as linear map L (2 x 3) from a point p on the face plane (before the
# unfolding) to its displacement in view coordinates (L %*% p). It grows from none
# (t = 0) to the full deformation (t = 1). NULL if there is none.
relax_at = function(net, f, t) {
	if (is.null(net$relax)) return(NULL)
	r = net$relax[[f]]
	t^2 * r$D %*% r$B
}

# apply the deformation of face f at stage t to the view coordinates xy (and z) of
# the points X on the face plane
relax_xy = function(xy, X, net, f, t) {
	L = relax_at(net, f, t)
	if (is.null(L)) return(xy)
	xy[, 1:2] = xy[, 1:2, drop = FALSE] + X %*% t(L)
	xy
}

# darker version of a color (factor: fraction of the brightness that is kept)
darken = function(col, factor = 0.6) {
	m = grDevices::col2rgb(col) * factor
	grDevices::rgb(m[1, ], m[2, ], m[3, ], maxColorValue = 255)
}

# The polyhedron at stage t of the unfolding: per face a rigid transformation
# (4 x 4) T, and the camera (unit vectors right, up, and cam, toward the viewer).
# Normals (nrm) point outward; dst are the distances of the face planes to the origin.
fold_frame = function(net, t, tilt) {
	V = net$V; F = net$F; nf = nrow(F)

	nrm = t(apply(F, 1, function(f) normalize(cross3(V[f[2], ] - V[f[1], ], V[f[3], ] - V[f[1], ]))))
	dst = rowSums(nrm * V[F[, 1], ])
	s = sign(dst)
	nrm = nrm * s
	dst = dst * s

	# rotation around the hinge with the parent face, composed with the parent's transformation
	T = vector("list", nf)
	T[[net$root]] = diag(4)
	Dk = net$D[net$kept, ]
	# the hinge of each face: the kept edge with its parent
	key = function(a, b) pmin(a, b) * (nf + 1) + pmax(a, b)
	hinge = match(key(seq_len(nf), net$parent), key(Dk$f1, Dk$f2))
	for (g in bfs_order(net)[-1]) {
		f = net$parent[g]
		k = hinge[g]
		a = V[Dk$v1[k], ]; u = normalize(V[Dk$v2[k], ] - a)
		theta = atan2(sum(u * cross3(nrm[g, ], nrm[f, ])), sum(nrm[g, ] * nrm[f, ]))
		T[[g]] = T[[f]] %*% rotation_axis(a, u, t * theta)
	}

	# view: from the tilted direction (t = 0) toward the normal of the center face (t = 1)
	n0 = nrm[net$root, ]
	east = cross3(c(0, 0, 1), n0)
	east = if (sqrt(sum(east^2)) < 1e-9) c(1, 0, 0) else normalize(east)
	north = cross3(n0, east)
	tl = tilt * pi / 180
	cam0 = normalize(cos(tl) * n0 - sin(tl) * (north + east) / sqrt(2))
	cam = (1 - t) * cam0 + t * n0
	# tilt = 180 and t = 0.5: the average is 0, so turn via the tilted side
	if (sqrt(sum(cam^2)) < 1e-9) cam = -(north + east) / sqrt(2)
	cam = normalize(cam)
	right = normalize(cross3(north, cam))
	up = cross3(cam, right)
	# rotation of the net (see mh_net)
	a = (if (is.null(net$angle)) 0 else net$angle) * pi / 180
	r0 = right
	right = cos(a) * r0 - sin(a) * up
	up = sin(a) * r0 + cos(a) * up
	list(T = T, nrm = nrm, dst = dst, right = right, up = up, cam = cam)
}

# Face transformations (as in net$tf, with an extra translation b) at stage t of
# the unfolding, and which parts of the faces and heal quads are seen (hidden
# surface removal). At t = 1, the transformations are equal to net$tf.
# Per face (and per heal quad, prefix h):
#   inside: the inside of the face is seen (its outside is turned away)
#   clip: the visible part in output coordinates (meters): NULL if the whole face
#     is visible, an empty polygon if it is hidden
#   visible: whether any part is visible
fold_tf = function(net, t, tilt) {
	fr = fold_frame(net, t, tilt)
	Q = rbind(fr$right, fr$up)
	V = net$V; F = net$F; nf = nrow(F)
	tf = lapply(seq_len(nf), function(f) {
		Tf = fr$T[[f]]
		tf = list(A = Q %*% Tf[1:3, 1:3], b = as.vector(Q %*% Tf[1:3, 4]), n = fr$nrm[f, ], d = fr$dst[f])
		L = relax_at(net, f, t)
		if (!is.null(L)) tf$A = tf$A + L
		tf
	})
	inside = vapply(seq_len(nf), function(f) sum((fr$T[[f]][1:3, 1:3] %*% fr$nrm[f, ]) * fr$cam) < 0, logical(1))
	# positions (x, y in meters, z: toward the viewer) of the vertices of each face
	Cm = cbind(fr$right, fr$up, fr$cam)
	tri = lapply(seq_len(nf), function(f) {
		X = fr$T[[f]] %*% rbind(t(V[F[f, ], ]), 1)
		relax_xy(t(X[1:3, ]) %*% Cm, V[F[f, ], ], net, f, t)
	})
	ring = function(p) list(rbind(p, p[1, ])[, 1:2] * R_EARTH)
	polys = lapply(tri, function(p) sf::st_polygon(ring(p)))
	depth = vapply(tri, function(p) mean(p[, 3]), numeric(1))

	# heal quads: only between faces that are seen from the same side
	h = net$heal
	if (identical(h$method, "relax")) h$f1 = h$f2 = h$v1 = h$v2 = integer()
	nh = length(h$f1)
	hinside = inside[h$f1]
	hok = inside[h$f1] == inside[h$f2]
	vpos = function(f, v) tri[[f]][F[f, ] == v, ]
	hq = lapply(which(hok), function(i) rbind(vpos(h$f1[i], h$v1[i]), vpos(h$f1[i], h$v2[i]), vpos(h$f2[i], h$v2[i]), vpos(h$f2[i], h$v1[i])))
	hpolys = vector("list", nh)
	hdepth = rep(NA_real_, nh)
	if (length(hq)) {
		# while folding, quads can be twisted
		q = sf::st_make_valid(sf::st_sfc(lapply(hq, function(p) sf::st_polygon(ring(p)))))
		q = lapply(q, polygonal)
		ids = which(hok)
		hok[ids] = !vapply(q, is.null, logical(1))
		hpolys[ids] = q
		hdepth[ids] = vapply(hq, function(p) mean(p[, 3]), numeric(1))
	}

	# hidden surface removal: each face (or quad) keeps the part that is not covered
	# by the faces (or quads) in front of it. Candidates are found with a spatial
	# index, on copies that are shrunk a little, so that neighbors that only share an
	# edge are not candidates.
	items = c(polys, hpolys[hok])
	d = c(depth, hdepth[hok])
	min_area = 1e-5 * 4 * pi * R_EARTH^2 / nf # smaller pieces are slivers (numerical noise)
	shrink = function(m) {
		c0 = colMeans(m[-nrow(m), , drop = FALSE])
		m * (1 - 1e-6) + rep(c0 * 1e-6, each = nrow(m))
	}
	shrunk = sf::st_sfc(lapply(items, function(p) map_sfg(p, shrink)))
	cand = sf::st_intersects(shrunk)
	clip = vector("list", length(items))
	for (k in seq_along(items)) {
		occ = setdiff(cand[[k]], k)
		occ = occ[d[occ] > d[k]]
		if (!length(occ)) next
		p = items[[k]]
		cover = if (length(occ) == 1) items[[occ]] else tryCatch(sf::st_union(sf::st_sfc(items[occ]))[[1]],
			error = function(e) sf::st_union(sf::st_make_valid(sf::st_sfc(items[occ])))[[1]])
		dp = polygonal(tryCatch(sf::st_difference(p, cover), error = function(e) sf::st_difference(sf::st_make_valid(p), sf::st_make_valid(cover))), min_area)
		clip[k] = if (is.null(dp)) list(sf::st_polygon()) else if (sfg_area(dp) > (1 - 1e-9) * sfg_area(p)) list(NULL) else list(dp)
	}
	empty = function(x) !is.null(x) && sf::st_is_empty(x)
	fclip = clip[seq_len(nf)]
	hclip = rep(list(sf::st_polygon()), nh)
	hclip[which(hok)] = clip[-seq_len(nf)]
	list(tf = tf, inside = inside, clip = fclip, visible = !vapply(fclip, empty, logical(1)),
		 poly = polys, hpoly = hpolys, hinside = hinside, hclip = hclip,
		 hvisible = hok & !vapply(hclip, empty, logical(1)))
}

# the polygonal part of an sfg (a POLYGON or MULTIPOLYGON), without parts not larger
# than min_area (in square meters; also degenerate parts); NULL if nothing is left
polygonal = function(g, min_area = 1) {
	parts = if (inherits(g, "POLYGON")) {
		list(unclass(g))
	} else if (inherits(g, "MULTIPOLYGON")) {
		unclass(g)
	} else if (inherits(g, "GEOMETRYCOLLECTION")) {
		do.call(c, lapply(unclass(g), function(x) if (inherits(x, "POLYGON")) list(unclass(x)) else if (inherits(x, "MULTIPOLYGON")) unclass(x) else list()))
	} else list()
	parts = parts[lengths(parts) > 0]
	if (length(parts)) parts = parts[vapply(parts, rings_area, numeric(1)) > min_area]
	if (!length(parts)) return(NULL)
	if (length(parts) == 1) sf::st_polygon(parts[[1]]) else sf::st_multipolygon(parts)
}

# area of a polygon given by its rings (the first is the exterior, the others holes)
rings_area = function(rings) {
	if (!length(rings)) return(0)
	a = vapply(rings, function(m) abs(sum(m[-1, 1] * m[-nrow(m), 2] - m[-nrow(m), 1] * m[-1, 2])) / 2, numeric(1))
	a[1] - sum(a[-1])
}

# area of a POLYGON or MULTIPOLYGON
sfg_area = function(g) {
	if (inherits(g, "POLYGON")) rings_area(unclass(g)) else sum(vapply(unclass(g), rings_area, numeric(1)))
}

# which faces (or quads) to keep for side "front", "inside" or "both"
side_ok = function(inside, side) {
	switch(side, front = !inside, inside = inside, both = rep(TRUE, length(inside)))
}

# faces in the order in which they are unfolded (breadth first from the root)
bfs_order = function(net) {
	n = length(net$parent)
	children = split(seq_len(n), factor(net$parent, levels = seq_len(n)))
	ord = integer(n)
	ord[1] = net$root
	m = 1L
	i = 1L
	while (i <= m) {
		ch = children[[ord[i]]]
		if (length(ch)) {
			ord[m + seq_along(ch)] = ch
			m = m + length(ch)
		}
		i = i + 1L
	}
	ord
}

# rotation by angle around the axis through point a with direction u (4 x 4)
rotation_axis = function(a, u, angle) {
	K = matrix(c(0, u[3], -u[2], -u[3], 0, u[1], u[2], -u[1], 0), 3)
	R = diag(3) + sin(angle) * K + (1 - cos(angle)) * K %*% K
	M = diag(4)
	M[1:3, 1:3] = R
	M[1:3, 4] = a - R %*% a
	M
}

# land rings (lon/lat matrices; holes are combined with NA rows for polypath) per face
land_per_face = function(land, net) {
	g = land_s2(land)
	nf = nrow(net$F)
	im = s2::s2_intersects_matrix(net$faces, g)
	res = vector("list", nf)
	ids = which(lengths(im) > 0)
	if (!length(ids)) return(res)
	pieces = sf::st_as_sfc(s2::s2_intersection(net$faces[ids], rep(g, length(ids))))
	for (i in seq_along(ids)) {
		p = pieces[[i]]
		if (inherits(p, "GEOMETRYCOLLECTION")) {
			p = sf::st_collection_extract(sf::st_sfc(p), "POLYGON", warn = FALSE)
			if (!length(p)) next
			p = sf::st_combine(p)[[1]]
		}
		polys = if (inherits(p, "POLYGON")) list(unclass(p)) else if (inherits(p, "MULTIPOLYGON")) unclass(p) else list()
		res[[ids[i]]] = lapply(polys, function(rings) do.call(rbind, lapply(seq_along(rings), function(j) {
			r = rings[[j]][, 1:2, drop = FALSE]
			if (j < length(rings)) rbind(r, NA) else r
		})))
	}
	res
}
