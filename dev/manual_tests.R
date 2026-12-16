# Manual tests: all options of myriahedral, standalone and in tmap
#
# Run section by section and inspect the plots. Requires the development
# versions of tmap (branch custom-crs) and myriahedral:

devtools::load_all("~/git/tmap")
devtools::load_all("~/git/myriahedral")

data(World, World_rivers, metro, land, package = "tmap")

# ---- 1. Meshes ---------------------------------------------------------------

# Platonic solids, not subdivided (level 0): exact nets of the solids
for (type in c("tetrahedron", "octahedron", "cube", "icosahedron", "dodecahedron")) {
	m = mh_mesh(type, level = 0)
	print(m)
	plot(mh_net(mesh = m), main = type)
}

# recursive subdivision: number of faces x4 per level
for (level in 0:5) {
	m = mh_mesh("icosahedron", level = level)
	print(m)
	plot(mh_net(mesh = m), main = paste("icosahedron, level", level))
}

# subdivided octahedron and cube (triangulated faces)
plot(mh_net(mesh = mh_mesh("octahedron", level = 4)), main = "octahedron, level 4")
plot(mh_net(mesh = mh_mesh("cube", level = 3)), main = "cube, level 3")

# rotation of the polyhedron (degrees around z, y, x): other mesh, so other cuts
plot(mh_net(mesh = mh_mesh("icosahedron", level = 0, rotation = c(0, 0, 0))), main = "icosahedron, no rotation")
plot(mh_net(mesh = mh_mesh("icosahedron", level = 0, rotation = c(30, 20, 10))), main = "icosahedron, rotated")
plot(mh_net(mesh = mh_mesh("cube", level = 0, rotation = c(45, 35.26, 0))), main = "cube, vertex at the pole")

# planned mesh types: error
try(mh_mesh("graticule"))
try(mh_mesh("coastline"))

# ---- 2. Weights ----------------------------------------------------------------

# land intact (default): cuts through the oceans
plot(mh_net(weights = mh_weights("land")), main = "land intact")

# oceans intact: cuts through the land
plot(mh_net(weights = mh_weights("ocean"), center = c(-160, -10)), main = "ocean intact")

# decay: distance (m) for the distance-to-coast terms
plot(mh_net(weights = mh_weights("land", decay = 300e3)), main = "land intact, decay 300 km")
plot(mh_net(weights = mh_weights("land", decay = 5000e3)), main = "land intact, decay 5000 km")

# custom land polygons (not cached): e.g. only Africa and Eurasia
afeur = World[World$continent %in% c("Africa", "Europe", "Asia"), ]
plot(mh_net(weights = mh_weights("land", land = afeur)), main = "Africa and Eurasia intact")

# custom weights: a function of the edge coordinates (one row per edge);
# high weights are kept, low weights are cut
w_lat = mh_weights("custom", fun = function(e) -abs(e$lat1 + e$lat2))       # cut near the poles
w_lon = mh_weights("custom", fun = function(e) -abs(e$lon1 - e$lon2))       # cut along meridians
w_rnd = mh_weights("custom", fun = function(e) runif(nrow(e)))              # random
plot(mh_net(mesh = mh_mesh(level = 3), weights = w_lat), main = "custom: cut near the poles")
plot(mh_net(mesh = mh_mesh(level = 3), weights = w_lon), main = "custom: cut along meridians")
plot(mh_net(mesh = mh_mesh(level = 3), weights = w_rnd), main = "custom: random")

# planned weight types: error
try(mh_weights("polyconic"))

# ---- 3. Net: center and healing ----------------------------------------------

# center: the face from which the net is unfolded (placed with north upward)
plot(mh_net(center = c(20, 20)), main = "center Africa")
plot(mh_net(center = c(-100, 40)), main = "center North America")
plot(mh_net(center = c(0, -90)), main = "center South Pole")

# healing of narrow slits (gap < heal * edge length)
plot(mh_net(heal = 0), main = "no healing")
plot(mh_net(heal = 0.1), main = "heal 0.1 (default)")
plot(mh_net(heal = 0.3), main = "heal 0.3")

# print and colors of the plot method
net = mh_net()
net
plot(net, col_land = "darkolivegreen3", col_ocean = "navy")

# caching: the second call is instant
system.time(mh_net(mesh = mh_mesh(level = 5)))
system.time(mh_net(mesh = mh_mesh(level = 5)))

# ---- 4. Unfolding spatial objects -------------------------------------------

net = mh_net()

# sf polygons (attributes are kept)
w = mh_unfold(World, net)
head(w)
sf::st_crs(w)$Name
plot(w["continent"])

# sfc, lines and points
r = mh_unfold(sf::st_geometry(World_rivers), net)
m = mh_unfold(metro, net)
class(r)

# outline and graticules
o = mh_outline(net)
g = mh_graticule(net, step = 15)
table(g$type)

plot(o, col = "lightblue", border = NA)
plot(sf::st_geometry(g), col = "grey60", lwd = 0.5, add = TRUE)
plot(sf::st_geometry(w), col = "grey90", border = "grey40", lwd = 0.3, add = TRUE)
plot(r, col = "steelblue", lwd = 0.5, add = TRUE)
plot(sf::st_geometry(m), pch = 16, cex = 0.3, add = TRUE)

# projected input (transformed to lon/lat first)
nc = sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
nc_utm = sf::st_transform(nc, 32617)
plot(sf::st_geometry(mh_unfold(nc_utm, net)), main = "NC (from UTM)")

# unfolding twice does nothing (same net); input without crs: error
identical(mh_unfold(w, net), w)
try(mh_unfold(sf::st_set_crs(World, NA), net))

# areas are almost preserved
a0 = as.numeric(sf::st_area(World))
a1 = as.numeric(sf::st_area(w))
summary(a1 / a0)

# ---- 5. Other plotting packages ------------------------------------------------

# ggplot2: fails with the local crs of the net, because sf::st_transform() (which
# coord_sf() calls) cannot transform a local (engineering) crs, not even to itself
if (requireNamespace("ggplot2", quietly = TRUE)) {
	library(ggplot2)
	try(print(ggplot() + geom_sf(data = w)))

	# workaround: remove the crs
	no_crs = function(x) sf::st_set_crs(x, NA)
	print(ggplot() +
		geom_sf(data = no_crs(mh_outline(net)), fill = "lightblue", color = NA) +
		geom_sf(data = no_crs(mh_graticule(net)), color = "grey70", linewidth = 0.2) +
		geom_sf(data = no_crs(w), aes(fill = continent), linewidth = 0.1) +
		coord_sf(datum = NA) +
		theme_void())
}

# ---- 6. tmap: ways to specify the map projection -------------------------------

library(tmap)
tmap_mode("plot")

# a net in tm_crs()
tm_shape(World) + tm_polygons("continent") + tm_crs(mh_net())

# a net in tm_shape(): also used for the transformation step (e.g. centroids)
tm_shape(World, crs = mh_net()) + tm_polygons("continent")

# a mesh or weights object: completed with the default net components
tm_shape(World) + tm_polygons() + tm_crs(mh_mesh("dodecahedron", level = 0))
tm_shape(World) + tm_polygons() + tm_crs(mh_weights("ocean"))

# pre-unfolded data (recognized: not unfolded again)
tm_shape(mh_unfold(World, net)) + tm_polygons("continent")
tm_shape(mh_unfold(World, net)) + tm_polygons("continent") + tm_crs(net)

# mixed: pre-unfolded + unfolded by tmap with the same net
tm_shape(mh_unfold(World, net)) + tm_polygons() +
	tm_shape(metro) + tm_dots() +
	tm_crs(net)

# tmap_crs_custom() directly, with an own transformation function (mirror)
mirror = tmap_crs_custom(function(x) {
	x = sf::st_transform(sf::st_geometry(x), 4326)
	sf::st_crs(x) = NA
	x * matrix(c(-1, 0, 0, 1), 2)
}, name = "Mirror")
mirror
tm_shape(World) + tm_polygons("continent") + tm_graticules() + tm_crs(mirror)

# invalid crs: informative error
try(tm_shape(World) + tm_polygons() + tm_crs(list(a = 1)))

# ---- 7. tmap: layers and map components ----------------------------------------

net = mh_net()

# all layer types
tm_shape(World) + tm_polygons("HPI") +
	tm_shape(World_rivers) + tm_lines(col = "steelblue") +
	tm_shape(metro) + tm_bubbles(size = "pop2020", fill = "gold") +
	tm_crs(net)

# text and labels (placement uses the unfolded polygons)
tm_shape(World) + tm_polygons() + tm_text("iso_a3", size = 0.4) + tm_crs(net)
tm_shape(World) + tm_polygons() + tm_labels("name", size = 0.4) + tm_crs(net)

# symbols at centroids (computed before unfolding)
tm_shape(World) + tm_polygons() + tm_symbols(size = "pop_est", fill = "red") + tm_crs(net)

# graticules (unfolded; labels are not shown) and grid (in the unfolded coordinates)
tm_shape(World) + tm_polygons() + tm_graticules(n.x = 12, n.y = 6, col = "grey50") + tm_crs(net)
tm_shape(World) + tm_polygons() + tm_grid() + tm_crs(net)

# earth boundary: outline of the net, with ocean (bg.color) and space (space.color)
tm_shape(World) + tm_polygons() + tm_crs(net) +
	tm_layout(earth_boundary = TRUE, bg.color = "lightblue1", space.color = "grey95",
			  earth_boundary.color = "navy", earth_boundary.lwd = 0.5)

# bounding box of the whole earth
tm_shape(metro) + tm_dots() + tm_crs(net, bbox = "FULL") + tm_layout(earth_boundary = TRUE)

# no data layers: only graticules and earth boundary
tm_graticules() + tm_crs(net) + tm_layout(earth_boundary = TRUE, bg.color = "lightblue1")

# a bounding box of a region (lon/lat), transformed with the net
tm_shape(World, bbox = sf::st_bbox(c(xmin = -20, ymin = -40, xmax = 55, ymax = 40), crs = 4326)) +
	tm_polygons() + tm_crs(net)

# components: compass and scalebar are removed, with a message
tm_shape(World) + tm_polygons("continent") + tm_crs(net) +
	tm_title("Myriahedral projection") +
	tm_compass() +   # removed (north differs per face)
	tm_scalebar() +  # removed (no meaningful units)
	tm_credits("van Wijk (2008)")

# facets (free coordinates per facet)
tm_shape(World) + tm_polygons("HPI") + tm_facets("continent") + tm_crs(net)

# facets with fixed coordinates
tm_shape(World) + tm_polygons("HPI") + tm_facets("continent", free.coords = FALSE) + tm_crs(net)

# styles
# (tm_style() resets all options, so call it before tm_crs())
tm_style("cobalt") + tm_shape(World) + tm_polygons("continent") + tm_crs(net) + tm_layout(earth_boundary = TRUE)

# oceans intact, land grey
tm_shape(World) + tm_polygons(fill = "grey85", col = NA) +
	tm_crs(mh_net(weights = "ocean", center = c(-160, -10))) +
	tm_layout(earth_boundary = TRUE, earth_boundary.lwd = 0.5, bg.color = "steelblue3", frame = FALSE)

# ---- 8. tmap: limitations ----------------------------------------------------

# raster data: not supported (yet)
try(print(tm_shape(land) + tm_raster("cover") + tm_crs(net)))

# basemaps: removed (no web mercator tiles for a local crs)
tm_basemap("OpenStreetMap") + tm_shape(World) + tm_polygons() + tm_crs(net)

# view mode: plot mode only (check what happens)
tmap_mode("view")
tm_shape(World) + tm_polygons("continent") + tm_crs(net)
tmap_mode("plot")

# ---- 9. Saving -------------------------------------------------------------------

f = tempfile(fileext = ".png")
tmap_save(tm_shape(World) + tm_polygons("continent") + tm_crs(net) + tm_layout(earth_boundary = TRUE),
		  f, width = 2000, height = 1600)
browseURL(f)
