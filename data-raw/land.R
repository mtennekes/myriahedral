# Land polygons (default for mh_weights()), exported as mh_land: the union of the countries of tmap's World data set
# (derived from Natural Earth, public domain), simplified.
mh_land = tmap::World |>
	sf::st_geometry() |>
	sf::st_transform(4326) |>
	s2::as_s2_geography(check = FALSE) |>
	s2::s2_rebuild() |>
	s2::s2_union_agg() |>
	s2::s2_simplify(tolerance = 5000) |>
	sf::st_as_sfc()

usethis::use_data(mh_land, overwrite = TRUE, compress = "xz")
