#' Edge weights of a myriahedral net
#'
#' Specifies the weights of the mesh edges. Edges with high weights are kept
#' (folded), edges with low weights are cut.
#'
#' * `"land"` keeps the land intact: edges are weighted by the fraction that
#'   lies on land, plus a term that increases with the distance to the coast
#'   for edges on land (so that the unavoidable slits stay short) and decreases
#'   with the distance to the coast for edges on sea (so that cuts are placed
#'   far from the coast).
#' * `"ocean"` keeps the oceans intact, in the same way.
#' * `"custom"`: `fun` is a function that takes a data frame with the columns
#'   `lon1`, `lat1`, `lon2`, and `lat2` (one row per edge) and returns the
#'   weights.
#'
#' Planned (not available yet): weights for graticule meshes that result in
#' polyconic, cylindric, and azimuthal layouts.
#'
#' @param type One of `"land"`, `"ocean"`, and `"custom"`. See details.
#' @param land Land polygons (an `sf` or `sfc` object). By default, a
#'   simplified union of the countries of Natural Earth.
#' @param decay Distance (in meters) used for the distance to the coast terms.
#' @param fun Function that computes the weights for `type = "custom"`.
#' @return An object of class `mh_weights`.
#' @export
mh_weights = function(type = "land", land = NULL, decay = 1500e3, fun = NULL) {
	planned = c("polyconic", "cylindric", "azimuthal", "hemispheres")
	if (type %in% planned) stop("weights type \"", type, "\" is not implemented yet", call. = FALSE)
	type = match.arg(type, c("land", "ocean", "custom"))

	if (type == "custom") {
		if (!is.function(fun)) stop("fun should be a function", call. = FALSE)
		f = function(V, D) {
			a = xyz2ll(V[D$v1, , drop = FALSE])
			b = xyz2ll(V[D$v2, , drop = FALSE])
			fun(data.frame(lon1 = a[, 1], lat1 = a[, 2], lon2 = b[, 1], lat2 = b[, 2]))
		}
		label = "custom weights"
		key = NULL
	} else {
		f = function(V, D) {
			land_s2 = land_s2(land)
			keep_s2 = if (type == "land") land_s2 else s2::s2_difference(s2::as_s2_geography(TRUE), land_s2)
			edge_weights(V, D, keep_s2, decay = decay)
		}
		label = paste(type, "intact")
		key = paste(type, decay)
	}
	structure(list(fun = f, type = type, land = land, key = key, label = label), class = "mh_weights")
}

land_s2 = function(land = NULL) {
	if (is.null(land)) land = get("land", envir = asNamespace("myriahedral"))
	land = sf::st_geometry(land)
	if (is.na(sf::st_crs(land))) stop("land should have a crs", call. = FALSE)
	land = sf::st_transform(land, 4326)
	s2::s2_union_agg(s2::s2_rebuild(s2::as_s2_geography(land, check = FALSE)))
}

#' @export
print.mh_weights = function(x, ...) {
	cat("Myriahedral weights: ", x$label, "\n", sep = "")
	invisible(x)
}
