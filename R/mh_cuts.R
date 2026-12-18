#' Cuts through spatial features
#'
#' `mh_cuts()` returns how far the cuts of a net run through each polygon, e.g.
#' each country. Only the cuts that remain open in the unfolded net are counted:
#' slits that are healed (see `heal` in [mh_net()]) are closed, so they do not
#' split anything. A feature is considered to be split when an open cut runs
#' through it for more than `tolerance` kilometers. Such a feature is
#' interrupted in the unfolded map: it is cut in two or more pieces, or it has a
#' gap.
#'
#' Healing closes a slit by filling the gap between its two sides, which adds
#' area. For most features this is negligible, but a small feature that is
#' crossed by a healed slit can be inflated considerably. Therefore,
#' `area_ratio` gives the area of each feature in the unfolded map relative to
#' its area on the sphere. Without healing, this ratio is close to 1 for all
#' features, since the projection is nearly equal-area.
#'
#' `mh_cut_lines()` returns the open cuts themselves, on the sphere.
#'
#' This can be used to compare nets, e.g. with different rotations of the mesh
#' (see [mh_mesh()]), and to choose a net in which the features of interest are
#' not split. See the article "Thematic world maps" on the package website for an example.
#'
#' Features that consist of several parts, such as countries with islands or
#' overseas territories, can also be torn apart along cuts through the sea. This
#' is not taken into account.
#'
#' @param x An `sf` or `sfc` object with polygons, with a crs.
#' @param net A myriahedral net, see [mh_net()].
#' @param tolerance Length (in km) of the open cuts through a feature below which
#'   it is not considered to be split. Cuts that only touch a coast line (e.g.
#'   because of differences in the level of detail) are ignored in this way.
#' @return `mh_cuts()`: a data frame with one row per feature and the columns
#'   `cut_length` (the length of the open cuts through the feature, in km),
#'   `split` (`cut_length > tolerance`), and `area_ratio` (the area in the
#'   unfolded map divided by the area on the sphere). `mh_cut_lines()`: an
#'   `sfc` object with the open cuts (multilinestring, in WGS84).
#' @example examples/mh_cuts.R
#' @export
mh_cuts = function(x, net, tolerance = 10) {
	if (!inherits(net, "mh_net")) stop("net should be an mh_net object (see mh_net)", call. = FALSE)
	if (!inherits(x, c("sf", "sfc"))) stop("x should be an sf or sfc object", call. = FALSE)
	g = sf::st_geometry(x)
	if (is.na(sf::st_crs(g))) stop("x should have a crs", call. = FALSE)
	if (!all(sf::st_dimension(g) == 2, na.rm = TRUE)) stop("x should contain polygons", call. = FALSE)
	g = sf::st_transform(g, 4326)
	gs = s2::s2_rebuild(s2::as_s2_geography(g, check = FALSE))
	len = s2::s2_length(s2::s2_intersection(gs, open_cuts(net))) / 1000
	a_sphere = s2::s2_area(gs, radius = R_EARTH)
	a_map = as.numeric(sf::st_area(unfold_sfc(g, net)))
	data.frame(cut_length = len, split = len > tolerance, area_ratio = ifelse(a_sphere > 0, a_map / a_sphere, NA_real_))
}

#' @rdname mh_cuts
#' @export
mh_cut_lines = function(net) {
	if (!inherits(net, "mh_net")) stop("net should be an mh_net object (see mh_net)", call. = FALSE)
	sf::st_as_sfc(open_cuts(net))
}

# the open cuts of a net (the cut edges that are not healed), as one s2 geography
open_cuts = function(net) {
	key = function(a, b) pmin(a, b) * (nrow(net$V) + 1) + pmax(a, b)
	cut = which(!net$kept)
	open = cut[!key(net$D$v1[cut], net$D$v2[cut]) %in% key(net$heal$v1, net$heal$v2)]
	if (!length(open)) return(s2::as_s2_geography("LINESTRING EMPTY"))
	ll = xyz2ll(net$V)
	vv = as.vector(rbind(net$D$v1[open], net$D$v2[open]))
	s2::s2_union_agg(s2::s2_make_line(ll[vv, 1], ll[vv, 2], feature_id = rep(seq_along(open), each = 2)))
}
