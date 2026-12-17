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
#' opposite side. Spatial objects are not healed, so all slits are visible.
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
mh_plot_fold = function(net, t = 0.5, tilt = 50, land = NULL, col_land = "#E3D3A8", col_ocean = "#7FB2D9",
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
		cbind(Y[, 1:3, drop = FALSE] %*% right, Y[, 1:3, drop = FALSE] %*% up, Y[, 1:3, drop = FALSE] %*% cam)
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
	list(T = T, nrm = nrm, dst = dst, right = right, up = up, cam = cam)
}

# Face transformations (as in net$tf, with an extra translation b) at stage t of
# the unfolding, and which faces are visible (facing the viewer). At t = 1, these
# are equal to net$tf.
fold_tf = function(net, t, tilt) {
	fr = fold_frame(net, t, tilt)
	Q = rbind(fr$right, fr$up)
	nf = nrow(net$F)
	tf = lapply(seq_len(nf), function(f) {
		Tf = fr$T[[f]]
		list(A = Q %*% Tf[1:3, 1:3], b = as.vector(Q %*% Tf[1:3, 4]), n = fr$nrm[f, ], d = fr$dst[f])
	})
	visible = vapply(seq_len(nf), function(f) sum((fr$T[[f]][1:3, 1:3] %*% fr$nrm[f, ]) * fr$cam) > 1e-9, logical(1))
	list(tf = tf, visible = visible)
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
