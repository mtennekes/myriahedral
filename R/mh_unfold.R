#' Unfold spatial objects
#'
#' Unfolds spatial objects with a myriahedral net. The result has planar
#' coordinates (in meters) in a local crs that belongs to the net.
#'
#' Features are clipped by the faces of the net. Polygons and lines that are cut
#' are returned as multi-polygons and multi-lines. Features are kept, also when
#' they are empty (which should not occur for valid input).
#'
#' With `t < 1`, spatial objects are placed on the polyhedron while it is
#' unfolded (as in [mh_plot_fold()]), viewed from the same direction. Only the
#' visible parts are returned: parts that are hidden behind other faces are
#' removed. By default, only the parts on the outside of the faces are returned.
#' With `side = "inside"`, the parts on faces that are seen from the inside
#' (mirrored) are returned instead, and with `side = "both"`, all visible parts.
#' The inside can be made darker with an overlay of
#' `mh_outline(net, t, side = "inside")`. This can be used to animate the
#' unfolding.
#'
#' @param x An `sf` or `sfc` object, with a crs.
#' @param net A myriahedral net, see [mh_net()].
#' @param t Stage of the unfolding: from `0` (the polyhedron) to `1` (the net).
#' @param tilt Tilt (in degrees) of the view at `t = 0`, see [mh_plot_fold()].
#' @param side Which side of the faces, when `t < 1`: `"front"` (the outside of
#'   the polyhedron, which faces the viewer), `"inside"` (faces that are turned
#'   away, seen from the inside), or `"both"`.
#' @return An object of the same class as `x`.
#' @example examples/mh_unfold.R
#' @export
mh_unfold = function(x, net, t = 1, tilt = 50, side = c("front", "inside", "both")) {
	if (!inherits(net, "mh_net")) stop("net should be an mh_net object (see mh_net)", call. = FALSE)
	if (!inherits(x, c("sf", "sfc"))) stop("x should be an sf or sfc object", call. = FALSE)
	stopifnot(length(t) == 1, t >= 0, t <= 1)
	side = match.arg(side)
	crs = sf::st_crs(x)
	if (crs == net$crs) return(x)
	if (is.na(crs)) stop("x should have a crs", call. = FALSE)

	g = if (t == 1 && side != "inside") {
		unfold_sfc(sf::st_geometry(x), net)
	} else {
		unfold_sfc(sf::st_geometry(x), net, ft = fold_tf(net, t, tilt), side = side)
	}
	if (inherits(x, "sf")) {
		sf::st_geometry(x) = g
		x
	} else {
		g
	}
}

#' Outline and graticules of a myriahedral net
#'
#' `mh_outline()` returns the outline of a net: the whole earth, unfolded. With
#' `t < 1`, it returns the visible part of the polyhedron, seen from `side`
#' (see [mh_unfold()]).
#' `mh_graticule()` returns unfolded graticules.
#'
#' @param net A myriahedral net, see [mh_net()].
#' @param step Distance (in degrees) between graticule lines.
#' @inheritParams mh_unfold
#' @return An `sfc` object (`mh_outline()`) or an `sf` object with the
#'   variables `type` (`"meridian"` or `"parallel"`) and `degree`
#'   (`mh_graticule()`).
#' @export
mh_outline = function(net, t = 1, tilt = 50, side = c("front", "inside", "both")) {
	if (!inherits(net, "mh_net")) stop("net should be an mh_net object (see mh_net)", call. = FALSE)
	stopifnot(length(t) == 1, t >= 0, t <= 1)
	side = match.arg(side)
	if (t == 1) {
		if (side == "inside") sf::st_sfc(sf::st_multipolygon(), crs = net$crs) else net$outline
	} else fold_outline(net, t, tilt, side = side)
}

#' @rdname mh_outline
#' @export
mh_graticule = function(net, step = 30, t = 1, tilt = 50, side = c("front", "inside", "both")) {
	lon = seq(-180, 180 - step, by = step)
	lat = seq(-90 + step, 90 - step, by = step)
	mer = lapply(lon, function(x) sf::st_linestring(cbind(x, seq(-90, 90, by = 1))))
	par = lapply(lat, function(y) sf::st_linestring(cbind(seq(-180, 180, by = 1), y)))
	g = sf::st_sf(type = rep(c("meridian", "parallel"), c(length(lon), length(lat))),
				  degree = c(lon, lat),
				  geometry = sf::st_sfc(c(mer, par), crs = 4326))
	mh_unfold(g, net, t = t, tilt = tilt, side = side)
}
