#' Create a myriahedral net
#'
#' Creates a myriahedral net (van Wijk, 2008): the earth is projected on a mesh
#' with many faces ([mh_mesh()]), which is cut open along the edges with the
#' lowest weights ([mh_weights()]) and unfolded in the plane. The net is the
#' map projection: use it to unfold spatial objects with [mh_unfold()], or
#' directly as `crs` in **tmap** (see details).
#'
#' The edges that are cut are chosen with a maximum spanning tree on the faces:
#' edges with high weights are kept (folded), the others are cut. Cuts cannot be
#' avoided completely: every vertex of the mesh needs a cut, so short slits
#' remain, also in the area to keep intact. Slits that are almost closed (gap
#' smaller than `heal` times the edge length) are healed.
#'
#' Within each face, the gnomonic projection is used, so area and angle
#' distortion is small, and decreases with the number of faces.
#'
#' By default (`heal_method = "relax"`), the slits are glued, and the net is
#' relaxed with an as-rigid-as-possible flattening (Liu et al., 2008). Also all
#' cuts through the area that is kept intact are glued, so that this area is
#' not cut at all. The faces are then deformed slightly. This applies to every
#' net, whatever its mesh and weights; use `heal = 0` for the rigid net, with
#' exactly gnomonic faces. Relaxed nets can also be animated: the deformation
#' grows during the unfolding.
#'
#' A net can be used as `crs` in [tmap::tm_crs()] and [tmap::tm_shape()] (this
#' requires **tmap** 4.5 or later). All layers, as well as
#' graticules, are then unfolded with the net:
#'
#' `tm_shape(World) + tm_polygons() + tm_crs(mh_net())`
#'
#' With `tm_crs(mh_net(), animate = TRUE)`, the unfolding is animated.
#'
#' Nets are cached during the session (unless custom land polygons are used),
#' so calling `mh_net()` repeatedly with the same arguments is fast.
#'
#' @param mesh The mesh, see [mh_mesh()]. A character value is passed on to
#'   `mh_mesh(type = )`.
#' @param weights The edge weights, see [mh_weights()]. A character value is
#'   passed on to `mh_weights(type = )`.
#' @param center Longitude and latitude of a point. The face that contains this
#'   point is placed upright (north up), and the rest of the net is laid out
#'   around it. This determines the orientation of the map, not the cuts: nets
#'   with different centers are the same, but rotated.
#' @param angle Rotation of the unfolded net (counterclockwise, in degrees).
#'   By default, the center face is north up. A rotation can make better use of
#'   the space of a (landscape) page. Unlike the `rotation` of the mesh (see
#'   [mh_mesh()]), this does not change the cuts.
#' @param heal Slits with a gap smaller than `heal` times the edge length are
#'   closed (healed). Use `0` to disable healing, also the gluing of the cuts
#'   through the area that is kept intact. See `heal_method`.
#' @param heal_method How slits are healed. With `"relax"` (the default), the
#'   two sides of a healed slit are glued, and the net is relaxed: the faces are
#'   deformed a little, as little as possible, so that the net is flat again.
#'   The angle that is missing at the vertices is spread over the surrounding
#'   faces, instead of filled. Also all cuts through the area that is kept
#'   intact are glued: the land (for `mh_weights("land")`) and the protected
#'   areas (see [mh_weights()]), so that these areas are not cut at all. The
#'   faces are then no longer exactly gnomonic, but area distortion stays small
#'   (within 10% for the countries of the world). With `"fill"`, the faces stay
#'   rigid, and the gap of a healed slit is filled when spatial objects are
#'   unfolded. This adds area, so small features that are crossed by a healed
#'   slit are inflated (see [mh_cuts()]).
#' @return An object of class `mh_net`.
#' @references van Wijk, J. J. (2008). Unfolding the Earth: Myriahedral
#'   Projections. *The Cartographic Journal*, 45(1), 32--42.
#'
#'   Liu, L., Zhang, L., Xu, Y., Gotsman, C., and Gortler, S. J. (2008). A
#'   Local/Global Approach to Mesh Parameterization. *Computer Graphics Forum*,
#'   27(5), 1495--1504.
#' @example examples/mh_net.R
#' @export
mh_net = function(mesh = mh_mesh(), weights = mh_weights(), center = c(20, 20), angle = 0, heal = 0.3, heal_method = c("relax", "fill")) {
	heal_method = match.arg(heal_method)
	if (is.character(mesh)) mesh = mh_mesh(type = mesh)
	if (is.character(weights)) weights = mh_weights(type = weights)
	if (!inherits(mesh, "mh_mesh")) stop("mesh should be an mh_mesh object (see mh_mesh)", call. = FALSE)
	if (!inherits(weights, "mh_weights")) stop("weights should be an mh_weights object (see mh_weights)", call. = FALSE)
	stopifnot(length(center) == 2, length(angle) == 1, is.finite(angle), length(heal) == 1, heal >= 0)

	key = if (is.null(weights$land) && !is.null(weights$key)) paste(mesh$key, weights$key, paste(center, collapse = ","), heal, heal_method) else NULL
	net = if (!is.null(key)) .cache[[key]] else NULL
	if (is.null(net)) {
		net = create_net(mesh = mesh, weights = weights, center = center, heal = heal, heal_method = heal_method)
		if (!is.null(key)) assign(key, net, envir = .cache)
	}
	rotate_net(net, angle)
}

rotation_2d = function(angle) {
	a = angle * pi / 180
	matrix(c(cos(a), sin(a), -sin(a), cos(a)), 2)
}

# rotate an unfolded net (counterclockwise) to the given angle
rotate_net = function(net, angle) {
	if (angle == net$angle) return(net)
	R = rotation_2d(angle - net$angle)
	net$P = lapply(net$P, function(p) p %*% t(R))
	net$tf = lapply(net$tf, function(tf) {
		tf$A = R %*% tf$A
		tf
	})
	if (!is.null(net$relax)) net$relax = lapply(net$relax, function(r) {
		r$D = R %*% r$D
		r
	})
	net$angle = angle
	net$name = net_name(net)
	net$crs = mh_engcrs(net$name)
	outline = sf::st_set_crs(net$outline, NA) * t(R)
	net$outline = sf::st_set_crs(outline, net$crs)
	net
}

# the name (and crs) identifies the net: the cuts and the layout (center and angle)
net_name = function(net) {
	h = sum((which(net$kept) * 2654435761) %% 2147483647) + sum(round(c(net$center, net$angle) * 1e6) * c(7919, 104729, 1299709))
	id = sprintf("%08x", as.integer(h %% 2147483647))
	paste0("Myriahedral (", net$mesh$label, ", ", net$weights$label, ", ", id, ")")
}

.cache = new.env(parent = emptyenv())

# the net with angle 0 (see rotate_net)
create_net = function(mesh, weights, center, heal, heal_method = "relax") {
	V = mesh$V; F = mesh$F
	D = mesh_dual(F)

	# weights and cut tree
	w = weights$fun(V, D)
	if (length(w) != nrow(D) || anyNA(w)) stop("the weights function should return one non-missing value per edge", call. = FALSE)
	# edges inside the (non-triangular) faces of a polyhedron are never cut
	if (!is.null(mesh$internal)) {
		ik = pmin(mesh$internal[, 1], mesh$internal[, 2]) * (nrow(V) + 1) + pmax(mesh$internal[, 1], mesh$internal[, 2])
		w[(D$v1 * (nrow(V) + 1) + D$v2) %in% ik] = Inf
	}
	kept = max_spanning_tree(nrow(F), D$f1, D$f2, w)

	# unfold
	cc = ll2xyz(center[1], center[2])
	cen = (V[F[, 1], ] + V[F[, 2], ] + V[F[, 3], ])
	root = which.max(cen %*% as.vector(cc))
	uf = unfold_tree(V, F, D, kept, root)

	# spherical faces as s2 polygons (used to clip spatial objects)
	ll = xyz2ll(V)
	faces = s2::s2_make_polygon(ll[as.vector(t(F)), 1], ll[as.vector(t(F)), 2], feature_id = rep(seq_len(nrow(F)), each = 3))

	u = list(V = V, F = F, D = D, kept = kept, root = root, parent = uf$parent, tf = uf$tf, P = uf$P, faces = faces,
			 precision = 1, mesh = mesh[setdiff(names(mesh), c("V", "F"))], weights = weights[setdiff(names(weights), c("fun", "glue"))],
			 center = center, angle = 0)
	u$name = net_name(u)
	u$crs = mh_engcrs(u$name)
	# slits to heal: cut edges of which the two images are close (gap < heal * edge length)
	cut_ids = which(!kept)
	pos = function(P, f, v) t(mapply(function(f, v) P[[f]][F[f, ] == v, ], f, v))
	ends = function(P) list(a1 = pos(P, D$f1[cut_ids], D$v1[cut_ids]), a2 = pos(P, D$f2[cut_ids], D$v1[cut_ids]),
						   b1 = pos(P, D$f1[cut_ids], D$v2[cut_ids]), b2 = pos(P, D$f2[cut_ids], D$v2[cut_ids]))
	gap = function(e) pmax(sqrt(rowSums((e$a1 - e$a2)^2)), sqrt(rowSums((e$b1 - e$b2)^2)))
	e = ends(uf$P)
	elen = sqrt(rowSums((V[D$v1[cut_ids], ] - V[D$v2[cut_ids], ])^2))
	heal_it = gap(e) < heal * elen
	Q = NULL
	if (heal_method == "relax" && heal > 0 && length(cut_ids)) {
		# also glue the cuts through the area that is kept intact
		ga = if (is.function(weights$glue)) weights$glue() else NULL
		if (!is.null(ga)) heal_it = heal_it | edge_fraction(V, D[cut_ids, ], ga, k = 20) > 0
		# glue the healed slits and relax the net (see relax_net); after relaxing, other
		# slits can be almost closed (e.g. in enclosed seas): glue these as well
		for (pass in 1:3) {
			if (!any(heal_it)) break
			Q = relax_net(F, uf$P, D, c(which(kept), cut_ids[heal_it]), root)
			more = !heal_it & gap(ends(Q)) < heal * elen
			if (!any(more)) break
			heal_it = heal_it | more
			if (pass == 3) Q = relax_net(F, uf$P, D, c(which(kept), cut_ids[heal_it]), root)
		}
	}
	hq = which(heal_it)
	hs = cut_ids[hq]
	vv = as.vector(rbind(D$v1[hs], D$v2[hs]))
	u$heal = list(
		lines = s2::s2_make_line(ll[vv, 1], ll[vv, 2], feature_id = rep(seq_along(hs), each = 2)),
		f1 = D$f1[hs], f2 = D$f2[hs], v1 = D$v1[hs], v2 = D$v2[hs], method = heal_method)
	if (heal_method == "relax") {
		# no gaps to fill
		if (!is.null(Q)) {
			u$relax = relax_disp(V, F, uf$P, Q)
			u$P = uf$P = Q
			u$tf = face_tf(V, F, Q)
		}
		u$heal$lines = u$heal$lines[0]
		quads = list()
	} else {
		quads = lapply(hq, function(i) sf::st_make_valid(sf::st_polygon(list(rbind(e$a1[i, ], e$b1[i, ], e$b2[i, ], e$a2[i, ], e$a1[i, ]) * R_EARTH))))
	}

	# outline of the unfolded net (the whole earth)
	tri = lapply(uf$P, function(p) sf::st_polygon(list(rbind(p, p[1, ]) * R_EARTH)))
	all = sf::st_sfc(c(tri, quads))
	all = all[sf::st_dimension(all) == 2]
	u$pinhole = 0.5 * (heal * mean(elen) * R_EARTH)^2
	all = sf::st_set_precision(all, u$precision)
	# the union can fail on (almost) degenerate heal quads: make the pieces valid first
	outline = tryCatch(sf::st_union(all), error = function(e) {
		all = sf::st_make_valid(all)
		sf::st_union(all[sf::st_dimension(all) == 2])
	})
	outline = fill_pinholes(outline, u$pinhole)
	# heal quads that were inside a pinhole are now separate pieces on top of the outline
	if (length(sf::st_cast(outline, "POLYGON")) > 1) outline = tryCatch(sf::st_union(sf::st_cast(outline, "POLYGON")), error = function(e) outline)
	sf::st_crs(outline) = u$crs
	u$outline = outline

	structure(u, class = "mh_net")
}

# local (engineering) crs of a net
mh_engcrs = function(name) {
	sf::st_crs(paste0("ENGCRS[\"", name, "\",EDATUM[\"", name, "\"],CS[Cartesian,2],",
					  "AXIS[\"x\",east,ORDER[1],LENGTHUNIT[\"metre\",1]],",
					  "AXIS[\"y\",north,ORDER[2],LENGTHUNIT[\"metre\",1]]]"))
}

#' @export
print.mh_net = function(x, ...) {
	cat("Myriahedral net\n")
	cat("  mesh:    ", x$mesh$label, " (", nrow(x$F), " faces)\n", sep = "")
	cat("  weights: ", x$weights$label, "\n", sep = "")
	cat("  cuts:    ", sum(!x$kept), " of ", length(x$kept), " edges (", length(x$heal$f1),
		if (identical(x$heal$method, "relax")) " glued" else " healed", ")\n", sep = "")
	cat("  center:  ", paste(x$center, collapse = ", "), if (!is.null(x$angle) && x$angle != 0) paste0(" (angle ", x$angle, ")"), "\n", sep = "")
	invisible(x)
}

#' @param x An `mh_net` object.
#' @param col_land,col_ocean Colors of land and ocean.
#' @param ... Passed on to [sf::plot_sf()].
#' @rdname mh_net
#' @export
plot.mh_net = function(x, col_land = "#F5EAC8", col_ocean = "#4A84B8", ...) {
	land = mh_unfold(myriahedral::mh_land, x)
	plot(sf::st_geometry(x$outline), col = col_ocean, border = NA, ...)
	plot(sf::st_geometry(land), col = col_land, border = NA, add = TRUE)
	invisible(x)
}
