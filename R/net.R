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
#' smaller than `heal` times the edge length) are healed when spatial objects
#' are unfolded.
#'
#' Within each face, the gnomonic projection is used, so area and angle
#' distortion is small, and decreases with the number of faces.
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
#'   closed, by filling the gap. Use `0` to disable healing. The filling adds
#'   area, so a larger value splits fewer features, but small features that are
#'   crossed by a healed slit are inflated (see [mh_cuts()]).
#' @return An object of class `mh_net`.
#' @references van Wijk, J. J. (2008). Unfolding the Earth: Myriahedral
#'   Projections. *The Cartographic Journal*, 45(1), 32--42.
#' @example examples/mh_net.R
#' @export
mh_net = function(mesh = mh_mesh(), weights = mh_weights(), center = c(20, 20), angle = 0, heal = 0.1) {
	if (is.character(mesh)) mesh = mh_mesh(type = mesh)
	if (is.character(weights)) weights = mh_weights(type = weights)
	if (!inherits(mesh, "mh_mesh")) stop("mesh should be an mh_mesh object (see mh_mesh)", call. = FALSE)
	if (!inherits(weights, "mh_weights")) stop("weights should be an mh_weights object (see mh_weights)", call. = FALSE)
	stopifnot(length(center) == 2, length(angle) == 1, is.finite(angle), length(heal) == 1, heal >= 0)

	key = if (is.null(weights$land) && !is.null(weights$key)) paste(mesh$key, weights$key, paste(center, collapse = ","), angle, heal) else NULL
	if (!is.null(key) && !is.null(.cache[[key]])) return(.cache[[key]])

	net = create_net(mesh = mesh, weights = weights, center = center, angle = angle, heal = heal)

	if (!is.null(key)) assign(key, net, envir = .cache)
	net
}

.cache = new.env(parent = emptyenv())

create_net = function(mesh, weights, center, angle, heal) {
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
	uf = unfold_tree(V, F, D, kept, root, angle)

	# spherical faces as s2 polygons (used to clip spatial objects)
	ll = xyz2ll(V)
	faces = s2::s2_make_polygon(ll[as.vector(t(F)), 1], ll[as.vector(t(F)), 2], feature_id = rep(seq_len(nrow(F)), each = 3))

	# the name (and crs) identifies the net: the cuts and the layout (center and angle)
	h = sum((which(kept) * 2654435761) %% 2147483647) + sum(round(c(center, angle) * 1e6) * c(7919, 104729, 1299709))
	id = sprintf("%08x", as.integer(h %% 2147483647))
	name = paste0("Myriahedral (", mesh$label, ", ", weights$label, ", ", id, ")")

	u = list(V = V, F = F, D = D, kept = kept, root = root, parent = uf$parent, tf = uf$tf, P = uf$P, faces = faces,
			 precision = 1, mesh = mesh[setdiff(names(mesh), c("V", "F"))], weights = weights[setdiff(names(weights), "fun")],
			 center = center, angle = angle, name = name, crs = mh_engcrs(name))
	# slits to heal: cut edges of which the two images are close (gap < heal * edge length)
	cut_ids = which(!kept)
	pos = function(f, v) t(mapply(function(f, v) uf$P[[f]][F[f, ] == v, ], f, v))
	a1 = pos(D$f1[cut_ids], D$v1[cut_ids]); a2 = pos(D$f2[cut_ids], D$v1[cut_ids])
	b1 = pos(D$f1[cut_ids], D$v2[cut_ids]); b2 = pos(D$f2[cut_ids], D$v2[cut_ids])
	gap = pmax(sqrt(rowSums((a1 - a2)^2)), sqrt(rowSums((b1 - b2)^2)))
	elen = sqrt(rowSums((V[D$v1[cut_ids], ] - V[D$v2[cut_ids], ])^2))
	hq = which(gap < heal * elen)
	hs = cut_ids[hq]
	vv = as.vector(rbind(D$v1[hs], D$v2[hs]))
	u$heal = list(
		lines = s2::s2_make_line(ll[vv, 1], ll[vv, 2], feature_id = rep(seq_along(hs), each = 2)),
		f1 = D$f1[hs], f2 = D$f2[hs], v1 = D$v1[hs], v2 = D$v2[hs])
	quads = lapply(hq, function(i) sf::st_make_valid(sf::st_polygon(list(rbind(a1[i, ], b1[i, ], b2[i, ], a2[i, ], a1[i, ]) * R_EARTH))))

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
	cat("  cuts:    ", sum(!x$kept), " of ", length(x$kept), " edges (", length(x$heal$f1), " healed)\n", sep = "")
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
