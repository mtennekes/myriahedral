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
#' With `protect`, cuts through the given polygons (e.g. a few countries) are
#' avoided even more: their edges get an extra weight, so the cuts are routed
#' around them where possible. The short slits that every vertex needs still
#' enter these polygons, but they stay narrow, so that they are usually healed.
#' Use [mh_cuts()] to check the result.
#'
#' Planned (not available yet): weights for graticule meshes that result in
#' polyconic, cylindric, and azimuthal layouts.
#'
#' @param type One of `"land"`, `"ocean"`, and `"custom"`. See details.
#' @param land Land polygons (an `sf` or `sfc` object). By default,
#'   [mh_land].
#' @param decay Distance (in meters) used for the distance to the coast terms.
#' @param fun Function that computes the weights for `type = "custom"`.
#' @param protect Polygons (an `sf` or `sfc` object) that should not be cut, if
#'   possible. See details.
#' @return An object of class `mh_weights`.
#' @export
mh_weights = function(type = "land", land = NULL, decay = 1500e3, fun = NULL, protect = NULL) {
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
	if (!is.null(protect)) {
		f0 = f
		prot = land_s2(protect)
		f = function(V, D) f0(V, D) + 2 * edge_fraction(V, D, prot)
		label = paste0(label, ", protected areas")
		key = NULL
	}
	# the area of which the cuts are glued by relaxed healing (see mh_net): the land
	# (for weights that keep the land intact) and the protected areas
	glue = function() {
		g = c(if (type == "land") list(land_s2(land)), if (!is.null(protect)) list(land_s2(protect)))
		if (!length(g)) NULL else if (length(g) == 1) g[[1]] else s2::s2_union(g[[1]], g[[2]])
	}
	structure(list(fun = f, glue = glue, type = type, land = land, protect = protect, key = key, label = label), class = "mh_weights")
}

land_s2 = function(land = NULL) {
	if (is.null(land)) land = myriahedral::mh_land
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
