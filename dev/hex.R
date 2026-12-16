# Hex stickers of the package (several variants, to choose from)
# Output: dev/hex/*.png; copy the chosen one to man/figures/logo.png
library(grid)
devtools::load_all("~/git/myriahedral", quiet = TRUE)

# hexagon (pointy top) in npc of a 518 x 600 device, slightly inset so the border is not clipped
hexagon = function(inset = 0.012) {
	a = seq(90, 390, by = 60) * pi / 180
	list(x = 0.5 + (0.5 - inset) * cos(a) / cos(pi / 6), y = 0.5 + (0.5 - inset) * sin(a))
}

# geometries of a net, rotated by 'angle' (degrees, NULL: long axis horizontal)
net_geoms = function(net, angle = NULL, grat_step = 30) {
	outline = sf::st_geometry(mh_outline(net))
	land = sf::st_geometry(mh_unfold(mh_land, net))
	grat = sf::st_geometry(mh_graticule(net, step = grat_step))
	co = sf::st_coordinates(outline)[, 1:2]
	if (is.null(angle)) {
		e = eigen(stats::cov(co))$vectors[, 1]
		angle = atan2(e[2], e[1])
	} else angle = angle * pi / 180
	R = matrix(c(cos(angle), sin(angle), -sin(angle), cos(angle)), 2) # rotates by -angle
	rot = function(x) { sf::st_crs(x) = NA; x * R }
	list(outline = rot(outline), land = rot(land), grat = rot(grat))
}

# width, height: size of the box (npc) the net is fitted in (or covers, with fill = TRUE); y: its center
make_hex = function(file, net, angle = NULL, width = 0.78, height = 0.48, y = 0.58, fill = FALSE,
					col_bg = "#14213D", col_border = "#E3D3A8", col_ocean = "#7FB2D9", col_land = "#E3D3A8",
					col_grat = "white", col_text = "white", text_y = 0.21, text_size = 22, family = "Avenir Next",
					band = NULL) {
	g = net_geoms(net, angle)
	b = sf::st_bbox(g$outline)
	w = b[["xmax"]] - b[["xmin"]]; h = b[["ymax"]] - b[["ymin"]]
	cx = (b[["xmin"]] + b[["xmax"]]) / 2; cy = (b[["ymin"]] + b[["ymax"]]) / 2
	asp = 600 / 518
	# map units per npc (x direction)
	s = if (fill) min(w / width, h / (height * asp)) else max(w / width, h / (height * asp))
	hx = hexagon()

	ragg::agg_png(file, width = 518, height = 600, background = "transparent", res = 144)
	grid.newpage()
	pushViewport(viewport(clip = polygonGrob(hx$x, hx$y)))
	grid.polygon(hx$x, hx$y, gp = gpar(fill = col_bg, col = NA))

	pushViewport(viewport(xscale = cx + c(-0.5, 0.5) * s, yscale = cy + (c(0, 1) - y) * s * asp))
	grid.draw(sf::st_as_grob(g$outline, gp = gpar(fill = col_ocean, col = NA)))
	grid.draw(sf::st_as_grob(g$grat, gp = gpar(col = col_grat, lwd = 0.6, alpha = 0.5)))
	grid.draw(sf::st_as_grob(g$land, gp = gpar(fill = col_land, col = NA)))
	popViewport()

	if (!is.null(band)) grid.rect(y = 0, height = text_y + 0.08, just = "bottom", gp = gpar(fill = band, col = NA))
	grid.text("myriahedral", x = 0.5, y = text_y, gp = gpar(col = col_text, fontfamily = family, fontface = "bold", fontsize = text_size))
	popViewport()
	grid.polygon(hx$x, hx$y, gp = gpar(fill = NA, col = col_border, lwd = 7))
	dev.off()
	invisible(file)
}

dir.create("~/git/myriahedral/dev/hex", showWarnings = FALSE)
out = function(f) file.path("~/git/myriahedral/dev/hex", f)

net3 = mh_net(mh_mesh(level = 3))
net4 = mh_net(mh_mesh(level = 4))
net_ocean = mh_net(mh_mesh(level = 3), weights = "ocean", center = c(-160, -10))
net_dodeca = mh_net(mh_mesh("dodecahedron", level = 0))
net_ico = mh_net(mh_mesh("icosahedron", level = 1))

# 1. navy, continents intact (level 3)
make_hex(out("hex1_navy.png"), net3)

# 2. navy, continents intact (level 4: finer)
make_hex(out("hex2_navy_fine.png"), net4)

# 3. cream, oceans intact
make_hex(out("hex3_cream_ocean.png"), net_ocean, col_bg = "#F4EEDC", col_border = "#14213D",
		 col_ocean = "#2E5E8C", col_land = "#D9C08F", col_text = "#14213D", col_grat = "white")

# 4. navy, dodecahedron
make_hex(out("hex4_dodecahedron.png"), net_dodeca, angle = 0, width = 0.8, height = 0.55, y = 0.6)

# 5. net filling the hexagon, name on a band
make_hex(out("hex5_fill.png"), net4, fill = TRUE, width = 1, height = 1, y = 0.5, col_bg = "#F4EEDC",
		 col_border = "#14213D", band = "#14213D", text_y = 0.2)

# 6. white, subdivided icosahedron (level 1)
make_hex(out("hex6_white_ico.png"), net_ico, col_bg = "white", col_border = "#2E5E8C",
		 col_ocean = "#7FB2D9", col_land = "#C9A96E", col_text = "#2E5E8C", width = 0.8, height = 0.55, y = 0.6)
