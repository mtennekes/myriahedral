test_that("meshes have the expected number of faces", {
	expect_equal(nrow(mh_mesh("icosahedron", level = 0)$F), 20)
	expect_equal(nrow(mh_mesh("icosahedron", level = 2)$F), 320)
	expect_equal(nrow(mh_mesh("octahedron", level = 0)$F), 8)
	expect_equal(nrow(mh_mesh("tetrahedron", level = 0)$F), 4)
	expect_equal(nrow(mh_mesh("cube", level = 0)$F), 12)          # 6 squares
	expect_equal(nrow(mh_mesh("dodecahedron", level = 0)$F), 36)  # 12 pentagons
	expect_error(mh_mesh("graticule"), "not implemented")
})

test_that("a net is a spanning tree of the faces", {
	net = mh_net(mh_mesh(level = 2))
	expect_s3_class(net, "mh_net")
	expect_equal(sum(net$kept), nrow(net$F) - 1)
})

test_that("internal edges of polyhedra are not cut", {
	net = mh_net(mesh = mh_mesh("dodecahedron", level = 0))
	expect_equal(sum(!net$kept), 30 - 11) # 30 edges, spanning tree of 12 pentagons
})

test_that("nets are cached", {
	expect_identical(mh_net(mh_mesh(level = 2)), mh_net(mh_mesh(level = 2)))
})

test_that("unfolding keeps features and areas", {
	world = sf::st_sf(id = 1:2, geometry = sf::st_sfc(
		sf::st_polygon(list(rbind(c(0, 0), c(10, 0), c(10, 10), c(0, 10), c(0, 0)))),
		sf::st_polygon(list(rbind(c(100, -30), c(120, -30), c(120, -10), c(100, -10), c(100, -30)))),
		crs = 4326))
	net = mh_net(mh_mesh(level = 4))
	u = mh_unfold(world, net)
	expect_s3_class(u, "sf")
	expect_equal(nrow(u), 2)
	expect_equal(sf::st_crs(u), net$crs)
	# small distortion: areas within 5%
	a0 = as.numeric(sf::st_area(world))
	a1 = as.numeric(sf::st_area(u))
	expect_true(all(abs(a1 / a0 - 1) < 0.05))
	# unfolding twice does nothing
	expect_identical(mh_unfold(u, net), u)
})

test_that("custom weights work", {
	w = mh_weights("custom", fun = function(e) abs(e$lat1 + e$lat2))
	net = mh_net(mesh = mh_mesh(level = 1), weights = w)
	expect_s3_class(net, "mh_net")
})

test_that("mh_plot_fold draws all stages", {
	net = mh_net(mh_mesh("cube", level = 0), center = c(0, 0))
	f = tempfile(fileext = ".png")
	grDevices::png(f)
	on.exit({ grDevices::dev.off(); unlink(f) })
	for (t in c(0, 0.5, 1)) expect_null(mh_plot_fold(net, t = t))
	expect_error(mh_plot_fold(net, t = 2))
	expect_error(mh_plot_fold("cube"))
})
