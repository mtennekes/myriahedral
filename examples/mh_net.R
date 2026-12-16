# continents intact (cuts through the oceans)
net = mh_net()
net
plot(net)

# oceans intact (cuts through the land)
plot(mh_net(weights = "ocean", center = c(-160, -10)))

# a plain dodecahedron
plot(mh_net(mesh = mh_mesh("dodecahedron", level = 0)))

\donttest{
# use in tmap (development version)
if (requireNamespace("tmap", quietly = TRUE) && exists("as_tmap_crs", asNamespace("tmap"))) {
	library(tmap)
	tm_shape(World) +
		tm_polygons("continent") +
		tm_graticules() +
		tm_crs(net) +
		tm_layout(earth_boundary = TRUE, bg.color = "lightblue")
}
}
