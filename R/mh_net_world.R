#' Nets for world maps of countries
#'
#' `mh_net_world()` creates a net that is optimized for thematic world maps, such
#' as choropleths: no country is split, the areas are almost right, and there is
#' an empty corner for the legend.
#'
#' The layouts differ in the way the continents are connected:
#'
#' * `"bering"`: America is attached to Russia, at the Bering Strait. All
#'   continents except Antarctica and Australia are connected via land.
#' * `"africa"`: South America is attached to West Africa. This resembles a
#'   conventional world map, with Africa and Europe in the middle.
#' * `"americas"`: as `"africa"`, but Australia is attached to South America, so
#'   that the Americas are in the middle.
#' * `"pacific"`: South America is attached to New Guinea, so that Oceania is in
#'   the middle.
#' * `"north_atlantic"`: North America is attached to Europe, via Greenland.
#'
#' In all layouts, Europe and Africa are cut apart in the Mediterranean Sea, from
#' the Strait of Gibraltar to the sea near Egypt. Without this cut, the countries
#' in the southwest of Europe are inflated. The mesh is rotated such that one of
#' its edges runs through the Strait of Gibraltar, so it cannot be changed.
#'
#' The net is rotated such that the map is as large as possible on the page,
#' given that there is space for a legend in the corner `legend`. North can
#' therefore be in any direction. By default, the corner is used for which the
#' continents in the middle are more or less upright.
#'
#' With `land_only = TRUE`, only the land has to fit on the page, instead of the
#' whole net. Antarctica and the French Southern Territories (remote islands
#' without a permanent population) are not taken into account. The land is then
#' much larger, provided that the map is drawn without the ocean and without these
#' two areas. The net is only rotated differently: the cuts and the shapes of the
#' countries are the same.
#'
#' Use [mh_cuts()] to check the distortion of the countries. See the
#' articles "World maps" and "Design your own net" on the package website for examples.
#'
#' @param layout How the continents are connected: one of `"bering"`,
#'   `"africa"`, `"americas"`, `"pacific"`, and `"north_atlantic"`. See details.
#' @param legend Corner that is kept empty for the legend: `"bottomleft"`,
#'   `"topleft"`, `"topright"`, or `"bottomright"`. By default, it depends on the
#'   layout (`"bottomleft"` for `"bering"`) and on `land_only`.
#' @param page Orientation of the map: `"landscape"` or `"portrait"`.
#' @param angle Rotation of the net (counterclockwise, in degrees), see
#'   [mh_net()]. If specified, `legend`, `page` and `land_only` are ignored.
#' @param heal See [mh_net()]. With higher values, there are fewer narrow slits in
#'   the oceans, but the areas of the countries are less accurate.
#' @param land_only Should the net be rotated for a map of the land only, so
#'   without the ocean? See details.
#' @return An object of class `mh_net`.
#' @example examples/mh_net_world.R
#' @export
mh_net_world = function(layout = c("bering", "africa", "americas", "pacific", "north_atlantic"), legend = NULL,
						page = c("landscape", "portrait"), angle = NULL, heal = 0.1, land_only = FALSE) {
	layout = match.arg(layout)
	page = match.arg(page)
	w = world_layout(layout)
	if (is.null(legend)) legend = if (land_only && !is.null(w$legend_land)) w$legend_land else w$legend
	legend = match.arg(legend, c("bottomleft", "topleft", "topright", "bottomright"))

	weights = mh_weights(land = w$land)
	# the land is determined by the layout, so the net can be cached
	weights["land"] = list(NULL)
	weights$key = paste("world", layout)
	weights$label = paste0("land intact, layout ", layout)

	net = mh_net(mh_mesh(level = 5, rotation = c(130.45, 76.84, -32.13)), weights, center = w$center, heal = heal)
	if (is.null(angle)) {
		shape = if (land_only) mh_unfold(main_land(), net) else net$outline
		angle = legend_angle(shape, legend, page, angle0 = net$angle)
	}
	rotate_net(net, angle)
}

# land polygons (with bridges and gaps), center and default legend corner of a layout
world_layout = function(layout) {
	poly = function(...) {
		m = matrix(c(...), ncol = 2, byrow = TRUE)
		sf::st_sfc(sf::st_polygon(list(rbind(m, m[1, ]))), crs = 4326)
	}
	# gaps: removed from the land, so that they can be cut
	bering = poly(-171, 63, -166.5, 63, -166.5, 69, -171, 69)
	gibraltar = poly(-6.8, 35.8, -5.6, 35.83, -4.3, 35.9, -4.3, 36.15, -5.6, 36.07, -6.8, 36.1)
	# bridges: added to the land, so that they are not cut
	sardinia = poly(7.8, 38.7, 10, 38.7, 13.5, 40.8, 10.5, 43.3, 8.3, 43.3)
	atlantic = poly(-36, -6, -8, 5, -12, 12, -36, 2)
	north_atlantic = poly(-55, 60, -40, 55, -12, 50, 0, 50, 8, 62, -10, 62, -45, 72)
	south_pacific = c(
		poly(150, -25, 180, -25, 180, -15, 150, -15),
		poly(-180, -25, -150, -25, -150, -12, -180, -12),
		poly(-150, -22, -68, -22, -68, -8, -150, -8))
	equator_pacific = c(
		poly(145, -6, 180, -6, 180, 3, 145, 3),
		poly(-180, -6, -130, -6, -130, 3, -180, 3),
		poly(-130, -6, -78, -6, -78, 3, -130, 3))
	indonesia = poly(95, -9, 141, -9, 141, 5, 95, 5)
	indonesia_australia = poly(95, -9, 115, -9, 115, -28, 155, -28, 155, -3, 125, 6, 95, 6)

	w = switch(layout,
		bering = list(bridges = NULL, center = c(10, 50), legend = "bottomleft"),
		africa = list(bridges = atlantic, center = c(15, 5), legend = "bottomright"),
		americas = list(bridges = c(atlantic, south_pacific, indonesia), center = c(-80, 10), legend = "bottomright", legend_land = "topleft"),
		pacific = list(bridges = c(equator_pacific, indonesia_australia), center = c(150, -10), legend = "bottomleft"),
		north_atlantic = list(bridges = north_atlantic, center = c(-20, 55), legend = "topleft"))
	bridges = if (is.null(w$bridges)) sardinia else c(w$bridges, sardinia)
	gaps = if (layout == "bering") gibraltar else c(gibraltar, bering)

	x = s2::s2_union(s2::s2_difference(land_s2(), land_s2(gaps)), land_s2(bridges))
	w$land = sf::st_as_sfc(s2::s2_rebuild(x, options = s2::s2_options(dimensions = "polygon")))
	w
}

# the land without Antarctica and the French Southern Territories (Kerguelen)
main_land = function() {
	x = sf::st_cast(myriahedral::mh_land, "POLYGON")
	remote = vapply(x, function(p) {
		lon = range(p[[1]][, 1])
		lat = max(p[[1]][, 2])
		lat < -60 || (lat < -45 && lon[1] > 60 && lon[2] < 80)
	}, logical(1))
	x[!remote]
}

# the angle for which the bounding box of the shape (an unfolded sfc, of a net with
# angle0) is smallest, given that a legend fits in the corner. ratio: width / height
# of the legend; size: its minimum height, relative to the square root of the area of
# the bounding box
legend_angle = function(shape, corner, page, angle0 = 0, ratio = 0.62, size = 0.35) {
	xy = sf::st_coordinates(shape)[, 1:2]
	res = vapply(0:359, function(angle) {
		p = xy %*% t(rotation_2d(angle - angle0))
		x = p[, 1] - min(p[, 1])
		y = p[, 2] - min(p[, 2])
		w = max(x)
		h = max(y)
		if (grepl("right", corner)) x = w - x
		if (grepl("top", corner)) y = h - y
		# height of the largest empty rectangle in the corner
		c(area = w * h, legend = min(pmax(x / ratio, y)) / sqrt(w * h), landscape = w >= h)
	}, numeric(3))
	ok = res["landscape", ] == (page == "landscape")
	fits = ok & res["legend", ] >= size
	i = if (any(fits)) which(fits)[which.min(res["area", fits])] else which(ok)[which.max(res["legend", ok])]
	i - 1
}
