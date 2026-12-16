#' Unfold spatial objects
#'
#' Unfolds spatial objects with a myriahedral net. The result has planar
#' coordinates (in meters) in a local crs that belongs to the net.
#'
#' Features are clipped by the faces of the net. Polygons and lines that are cut
#' are returned as multi-polygons and multi-lines. Features are kept, also when
#' they are empty (which should not occur for valid input).
#'
#' @param x An `sf` or `sfc` object, with a crs.
#' @param net A myriahedral net, see [mh_net()].
#' @return An object of the same class as `x`.
#' @example examples/mh_unfold.R
#' @export
mh_unfold = function(x, net) {
	if (!inherits(net, "mh_net")) stop("net should be an mh_net object (see mh_net)", call. = FALSE)
	if (!inherits(x, c("sf", "sfc"))) stop("x should be an sf or sfc object", call. = FALSE)
	crs = sf::st_crs(x)
	if (crs == net$crs) return(x)
	if (is.na(crs)) stop("x should have a crs", call. = FALSE)

	g = unfold_sfc(sf::st_geometry(x), net)
	if (inherits(x, "sf")) {
		sf::st_geometry(x) = g
		x
	} else {
		g
	}
}

#' Outline and graticules of a myriahedral net
#'
#' `mh_outline()` returns the outline of a net: the whole earth, unfolded.
#' `mh_graticule()` returns unfolded graticules.
#'
#' @param net A myriahedral net, see [mh_net()].
#' @param step Distance (in degrees) between graticule lines.
#' @return An `sfc` object (`mh_outline()`) or an `sf` object with the
#'   variables `type` (`"meridian"` or `"parallel"`) and `degree`
#'   (`mh_graticule()`).
#' @export
mh_outline = function(net) {
	if (!inherits(net, "mh_net")) stop("net should be an mh_net object (see mh_net)", call. = FALSE)
	net$outline
}

#' @rdname mh_outline
#' @export
mh_graticule = function(net, step = 30) {
	lon = seq(-180, 180 - step, by = step)
	lat = seq(-90 + step, 90 - step, by = step)
	mer = lapply(lon, function(x) sf::st_linestring(cbind(x, seq(-90, 90, by = 1))))
	par = lapply(lat, function(y) sf::st_linestring(cbind(seq(-180, 180, by = 1), y)))
	g = sf::st_sf(type = rep(c("meridian", "parallel"), c(length(lon), length(lat))),
				  degree = c(lon, lat),
				  geometry = sf::st_sfc(c(mer, par), crs = 4326))
	mh_unfold(g, net)
}
