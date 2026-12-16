#' Land polygons
#'
#' The land of the world: the union of the countries of Natural Earth
#' (<https://www.naturalearthdata.com>, public domain), simplified (tolerance
#' 5 km). Used by default in [mh_weights()] to determine where to cut.
#'
#' @format An `sfc` object with one multipolygon, in WGS84 (EPSG:4326).
#' @source Natural Earth, via the `World` data set of the **tmap** package.
"mh_land"
