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

test_that("folding ends with the unfolded net", {
	net = mh_net(mh_mesh(level = 2))
	ft = fold_tf(net, 1, 50)
	expect_true(all(ft$visible))
	pos = vapply(seq_along(ft$tf), function(f) max(abs(t(ft$tf[[f]]$A %*% t(net$V[net$F[f, ], ]) + ft$tf[[f]]$b) - net$P[[f]])), numeric(1))
	expect_lt(max(pos), 1e-9)
	# at t = 0, half of the polyhedron is visible: a disk with (almost) the earth's radius
	a = as.numeric(sf::st_area(mh_outline(net, t = 0)))
	expect_equal(a / (pi * R_EARTH^2), 1, tolerance = 0.05)
	u = mh_unfold(mh_land, net, t = 0.5)
	expect_equal(nrow(u), nrow(mh_land))
	expect_equal(sf::st_crs(u), net$crs)
})

test_that("hidden parts are removed, and the inside can be shown", {
	# rigid faces: the front and the inside add up exactly
	net = mh_net(mh_mesh(level = 2), heal_method = "fill")
	# at t = 0, the polyhedron is convex: the inside is not visible
	ft = fold_tf(net, 0, 50)
	expect_false(any(ft$visible & ft$inside))
	expect_true(all(sf::st_is_empty(mh_outline(net, t = 0, side = "inside"))))
	# during the unfolding, it is
	ft = fold_tf(net, 0.3, 50)
	expect_true(any(ft$visible & ft$inside))
	a = vapply(c("front", "inside", "both"), function(s) as.numeric(sum(sf::st_area(mh_outline(net, t = 0.3, side = s)))), numeric(1))
	expect_gt(a[["inside"]], 0)
	expect_equal(a[["front"]] + a[["inside"]], a[["both"]], tolerance = 1e-3)
	u = mh_unfold(mh_land, net, t = 0.3, side = "both")
	expect_equal(nrow(u), nrow(mh_land))
	expect_true(all(sf::st_is_empty(mh_unfold(mh_land, net, side = "inside"))))
	# relaxed faces: they can overlap a little while folding
	net = mh_net(mh_mesh(level = 2))
	# but the faces stay connected along the folds
	ft = fold_tf(net, 0.5, 50)
	k = which(net$kept)
	pos = function(f, v) project_face(xyz2ll(net$V[v, , drop = FALSE]), ft$tf[[f]])
	gap = vapply(k, function(i) max(abs(pos(net$D$f1[i], net$D$v1[i]) - pos(net$D$f2[i], net$D$v1[i]))), numeric(1))
	expect_lt(max(gap), 1e-3)
	a = vapply(c("front", "inside", "both"), function(s) as.numeric(sum(sf::st_area(mh_outline(net, t = 0.3, side = s)))), numeric(1))
	expect_equal(a[["front"]] + a[["inside"]], a[["both"]], tolerance = 1e-2)
})

test_that("unfolded polygons keep all their parts while folding", {
	skip_if_not_installed("tmap")
	data(World, package = "tmap", envir = environment())
	net = mh_net()
	# the union of the pieces of a country can also contain (collapsed) lines;
	# casting such a geometry collection would keep only its first part
	expect_no_warning(u <- mh_unfold(World, net, t = 0.1, side = "both"))
	expect_true(all(sf::st_geometry_type(u) == "MULTIPOLYGON"))
})

test_that("the net can be rotated", {
	net0 = mh_net(mh_mesh(level = 2))
	net = mh_net(mh_mesh(level = 2), angle = 90)
	expect_false(net$name == net0$name)
	# rotated 90 degrees counterclockwise: (x, y) -> (-y, x)
	expect_equal(net$P[[net$root]], cbind(-net0$P[[net0$root]][, 2], net0$P[[net0$root]][, 1]))
	b0 = sf::st_bbox(net0$outline); b = sf::st_bbox(net$outline)
	expect_equal(unname(b["xmax"]), -unname(b0["ymin"]), tolerance = 1e-6)
	# the folding ends with the rotated net
	ft = fold_tf(net, 1, 50)
	pos = vapply(seq_along(ft$tf), function(f) max(abs(t(ft$tf[[f]]$A %*% t(net$V[net$F[f, ], ]) + ft$tf[[f]]$b) - net$P[[f]])), numeric(1))
	expect_lt(max(pos), 1e-9)
})

test_that("cuts through polygons are measured, and areas can be protected", {
	skip_if_not_installed("tmap")
	data(World, package = "tmap", envir = environment())
	# rigid net with little healing, so that countries are split
	net = mh_net(mh_mesh(level = 3), heal = 0.1, heal_method = "fill")
	cuts = mh_cuts(World, net)
	expect_equal(nrow(cuts), nrow(World))
	expect_true(any(cuts$split))
	expect_s3_class(mh_cut_lines(net), "sfc")
	split = World[cuts$split, ]
	net2 = mh_net(mh_mesh(level = 3), weights = mh_weights(protect = split), heal = 0.1, heal_method = "fill")
	expect_lt(sum(mh_cuts(split, net2)$split), nrow(split))
	expect_error(mh_cuts(sf::st_centroid(sf::st_geometry(World)), net))
})

test_that("healing inflates the features it crosses, and the outline is one piece", {
	net = mh_net(mh_mesh("icosahedron", 3), heal = 0.5, heal_method = "fill")
	x = mh_cuts(mh_land, net)
	expect_true(all(x$area_ratio > 0.99, na.rm = TRUE))
	net0 = mh_net(mh_mesh("icosahedron", 3), heal = 0)
	expect_true(all(abs(mh_cuts(mh_land, net0)$area_ratio - 1) < 0.01, na.rm = TRUE))
	# the faces are rigid: no angle distortion
	expect_true(all(mh_cuts(mh_land, net0)$angle_dist < 1e-4, na.rm = TRUE))
	expect_length(sf::st_cast(mh_outline(net), "POLYGON"), 1)
})

test_that("relaxed healing glues the cuts through land, with small area distortion", {
	net = mh_net(mh_mesh("icosahedron", 3))
	expect_s3_class(net, "mh_net")
	expect_false(is.null(net$relax))
	x = mh_cuts(mh_land, net)
	expect_false(any(x$split))
	big = x$area_ratio[as.numeric(sf::st_area(mh_land)) > 1e11]
	expect_true(all(big > 0.85 & big < 1.15))
	expect_true(all(x$angle_dist > 0 & x$angle_dist < 30, na.rm = TRUE))
	expect_length(sf::st_cast(mh_outline(net), "POLYGON"), 1)
	# the folding ends with the relaxed net
	ft = fold_tf(net, 1, 50)
	f = 7
	ll = xyz2ll(net$V[net$F[f, ], ])
	expect_equal(project_face(ll, ft$tf[[f]]), project_face(ll, net$tf[[f]]), tolerance = 1e-6)
	expect_s3_class(mh_unfold(mh_land, net, t = 0.5), "sfc")
	# heal = 0: the rigid net
	expect_null(mh_net(mh_mesh("icosahedron", 3), heal = 0)$relax)
})

test_that("bridges and gaps in the land polygons change the cuts", {
	poly = function(...) {
		m = matrix(c(...), ncol = 2, byrow = TRUE)
		sf::st_sfc(sf::st_polygon(list(rbind(m, m[1, ]))), crs = 4326)
	}
	u = function(x) s2::s2_union_agg(s2::as_s2_geography(x))
	land = s2::s2_difference(u(mh_land), u(poly(-171, 63, -166.5, 63, -166.5, 69, -171, 69)))
	# pieces of land that are simplified to points or lines should not give an error
	land = s2::s2_union(land, u(poly(-36, -6, -8, 5, -12, 12, -36, 2)))
	land = s2::s2_rebuild(land, options = s2::s2_options(dimensions = "polygon"))
	net = mh_net(mh_mesh(level = 3), mh_weights(land = sf::st_as_sfc(land)))
	pts = sf::st_sfc(sf::st_point(c(-50, -10)), sf::st_point(c(20, 5)), crs = 4326)
	ratio = function(net) {
		xy = sf::st_coordinates(mh_unfold(pts, net))
		sqrt(sum((xy[1, ] - xy[2, ])^2)) / as.numeric(sf::st_distance(pts)[1, 2])
	}
	expect_lt(ratio(net), 1.1)
	expect_gt(ratio(mh_net(mh_mesh(level = 3))), 1.5)
})

test_that("rotating a net does not change anything else", {
	pts = sf::st_sfc(sf::st_point(c(10, 50)), sf::st_point(c(-60, -10)), sf::st_point(c(134, -25)), crs = 4326)
	xy = function(net, ...) sf::st_coordinates(mh_unfold(pts, net, ...))
	for (method in c("relax", "fill")) {
		net = mh_net(mh_mesh(level = 2), heal_method = method)
		net2 = mh_net(mh_mesh(level = 2), heal_method = method, angle = 90)
		expect_false(net$crs == net2$crs)
		expect_equal(unname(xy(net2)), unname(cbind(-xy(net)[, 2], xy(net)[, 1])), tolerance = 1e-6)
		b = sf::st_bbox(mh_outline(net))
		b2 = sf::st_bbox(mh_outline(net2))
		expect_equal(b2[["xmax"]] - b2[["xmin"]], b[["ymax"]] - b[["ymin"]], tolerance = 1e-6)
		# the unfolding still ends with the unfolded net
		p = xyz2ll(net2$V[net2$F[5, ], ])
		expect_equal(project_face(p, fold_tf(net2, 1, 50)$tf[[5]]), project_face(p, net2$tf[[5]]), tolerance = 1e-6)
	}
})

test_that("world nets do not split countries, and have space for a legend", {
	skip_on_cran()
	skip_if_not_installed("tmap")
	data(World, package = "tmap", envir = environment())
	World = World[World$continent != "Antarctica", ]
	net = mh_net_world()
	x = mh_cuts(World, net)
	expect_false(any(x$split))
	expect_lt(max(abs(x$area_ratio - 1)), 0.08)
	expect_lt(abs(x$area_ratio[World$name == "Spain"] - 1), 0.01)
	for (page in c("landscape", "portrait")) for (legend in c("bottomleft", "topleft", "topright", "bottomright")) {
		o = mh_outline(mh_net_world(legend = legend, page = page))
		b = sf::st_bbox(o)
		w = b[["xmax"]] - b[["xmin"]]
		h = b[["ymax"]] - b[["ymin"]]
		expect_equal(w > h, page == "landscape")
		lh = 0.34 * sqrt(w * h)
		x0 = if (grepl("left", legend)) b[["xmin"]] else b[["xmax"]] - 0.62 * lh
		y0 = if (grepl("bottom", legend)) b[["ymin"]] else b[["ymax"]] - lh
		box = sf::st_as_sfc(sf::st_bbox(c(xmin = x0, ymin = y0, xmax = x0 + 0.62 * lh, ymax = y0 + lh), crs = sf::st_crs(o)))
		expect_length(sf::st_intersects(box, o)[[1]], 0)
	}
	expect_equal(mh_net_world(angle = 20)$angle, 20)
	expect_error(mh_net_world("mars"))
})

test_that("land-only world nets make the land larger, with space for a legend", {
	skip_on_cran()
	skip_if_not_installed("tmap")
	data(World, package = "tmap", envir = environment())
	World = World[!World$iso_a3 %in% c("ATA", "ATF"), ]
	net = mh_net_world(land_only = TRUE)
	expect_identical(net$kept, mh_net_world()$kept)
	width = function(b) b[["xmax"]] - b[["xmin"]]
	expect_lt(width(sf::st_bbox(mh_unfold(World, net))), 0.75 * width(sf::st_bbox(mh_outline(mh_net_world()))))
	for (page in c("landscape", "portrait")) for (legend in c("bottomleft", "topleft", "topright", "bottomright")) {
		x = mh_unfold(sf::st_geometry(World), mh_net_world(legend = legend, page = page, land_only = TRUE))
		b = sf::st_bbox(x)
		w = width(b)
		h = b[["ymax"]] - b[["ymin"]]
		expect_equal(w > h, page == "landscape")
		lh = 0.34 * sqrt(w * h)
		x0 = if (grepl("left", legend)) b[["xmin"]] else b[["xmax"]] - 0.62 * lh
		y0 = if (grepl("bottom", legend)) b[["ymin"]] else b[["ymax"]] - lh
		box = sf::st_as_sfc(sf::st_bbox(c(xmin = x0, ymin = y0, xmax = x0 + 0.62 * lh, ymax = y0 + lh), crs = sf::st_crs(x)))
		expect_length(sf::st_intersects(box, x)[[1]], 0)
	}
})
