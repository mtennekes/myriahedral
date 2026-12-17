# Hex sticker, variant 1 (navy, continents intact), with color variants
# Output: dev/hex/hex1_*.png; copy the chosen one to man/figures/logo.png (now: g_package_default)
library(grid)
devtools::load_all("~/git/myriahedral", quiet = TRUE)
# helper functions hexagon() and net_geoms() of hex.R
eval(parse(text = readLines("~/git/myriahedral/dev/hex.R")[1:58]))

W = 518; H = 600

# hexagon vertices in pixels (pointy top), inset so that the border is not clipped
hex_px = function(inset = 0.012) {
	h = hexagon(inset)
	cbind(h$x * W, h$y * H)
}

# inward distance (pixels) of points P to each hexagon edge
edge_dist = function(P, hx) {
	n = nrow(hx) - 1
	sapply(seq_len(n), function(i) {
		a = hx[i, ]; b = hx[i + 1, ]
		d = b - a; nrm = c(-d[2], d[1]) / sqrt(sum(d^2)) # inward for counter-clockwise vertices
		min((P[, 1] - a[1]) * nrm[1] + (P[, 2] - a[2]) * nrm[2])
	})
}

make_hex1 = function(file, g, col_ocean, col_land, scale_px, x0, y0, text_y = 0.25, text_size = 25,
					 col_bg = "#14213D", col_border = "#E3D3A8", col_text = "white", family = "Avenir Next") {
	b = sf::st_bbox(g$outline)
	cx = (b[["xmin"]] + b[["xmax"]]) / 2; cy = (b[["ymin"]] + b[["ymax"]]) / 2
	upp = scale_px # map units per pixel
	hx = hexagon()
	ragg::agg_png(file, width = W, height = H, background = "transparent", res = 144)
	grid.newpage()
	pushViewport(viewport(clip = polygonGrob(hx$x, hx$y)))
	grid.polygon(hx$x, hx$y, gp = gpar(fill = col_bg, col = NA))
	pushViewport(viewport(xscale = cx + (c(0, 1) - x0) * W * upp, yscale = cy + (c(0, 1) - y0) * H * upp))
	grid.draw(sf::st_as_grob(g$outline, gp = gpar(fill = col_ocean, col = NA)))
	grid.draw(sf::st_as_grob(g$grat, gp = gpar(col = "white", lwd = 0.6, alpha = 0.5)))
	grid.draw(sf::st_as_grob(g$land, gp = gpar(fill = col_land, col = NA)))
	popViewport()
	grid.text("myriahedral", x = 0.5, y = text_y, gp = gpar(col = col_text, fontfamily = family, fontface = "bold", fontsize = text_size))
	popViewport()
	grid.polygon(hx$x, hx$y, gp = gpar(fill = NA, col = col_border, lwd = 7))
	dev.off()
}

net = mh_net(mh_mesh(level = 3))
g = net_geoms(net)

# size: as in the first version (net fitted in a box of 0.78 x 0.48 npc)
b = sf::st_bbox(g$outline)
w = b[["xmax"]] - b[["xmin"]]; h = b[["ymax"]] - b[["ymin"]]
upp = max(w / 0.78, h / (0.48 * H / W)) / W

# position and size: equal distances to the left, right, and top-left edges, and as
# large as possible while keeping clear of the label
co0 = sf::st_coordinates(g$outline)[, 1:2]
co0 = cbind(co0[, 1] - (b[["xmin"]] + b[["xmax"]]) / 2, co0[, 2] - (b[["ymin"]] + b[["ymax"]]) / 2)
hx = hex_px()
# edges (counter-clockwise from the top vertex): 1 top-left, 2 left, 3 bottom-left, 4 bottom-right, 5 right, 6 top-right
fit = function(upp) {
	co = co0 / upp
	d = edge_dist(cbind(co[, 1] + 0.5 * W, co[, 2] + 0.5 * H), hx)
	x0 = 0.5 + (d[5] - d[2]) / 2 / W
	f = function(y0) { d = edge_dist(cbind(co[, 1] + x0 * W, co[, 2] + y0 * H), hx); d[1] - d[2] }
	y0 = uniroot(f, c(0.3, 0.8))$root
	d = edge_dist(cbind(co[, 1] + x0 * W, co[, 2] + y0 * H), hx)
	list(x0 = x0, y0 = y0, upp = upp, d = d, bottom = min(co[, 2] + y0 * H) / H)
}
label_top = 0.30 # npc: the map should stay above this
y_shift = 0.025 # npc: afterwards, move the map up (more space above the label)
upps = upp * seq(0.8, 1.3, by = 0.005)
fits = lapply(upps, fit)
ok = vapply(fits, function(f) f$bottom >= label_top && all(f$d > 0), logical(1))
best = fits[[which(ok)[1]]] # smallest upp = largest map
p = c(best$x0, best$y0 + y_shift); upp = best$upp
cat("position:", round(p, 3), " size factor:", round(upps[which(ok)[1]] / upps[41], 3),
	" distances (top-left, left, right):", round(best$d[c(1, 2, 5)]), " bottom:", round(best$bottom, 3), "\n")

cols = list(
	a_sea_brighter     = c(ocean = "#A9D2F0", land = "#E3D3A8"),
	b_land_darker      = c(ocean = "#7FB2D9", land = "#C9A96E"),
	c_both             = c(ocean = "#A9D2F0", land = "#C9A96E"),
	d_max_contrast     = c(ocean = "#CFE6F7", land = "#B08A4E"),
	e_land_lighter     = c(ocean = "#6FA3CF", land = "#F5EAC8"),
	f_sea_darker       = c(ocean = "#4F86BA", land = "#EADBB0"),
	g_package_default  = c(ocean = "#4A84B8", land = "#F5EAC8")) # used for the logo (same as the package defaults)

for (nm in names(cols)) {
	make_hex1(file.path("~/git/myriahedral/dev/hex", paste0("hex1_", nm, ".png")), g,
			  col_ocean = cols[[nm]][["ocean"]], col_land = cols[[nm]][["land"]], scale_px = upp, x0 = p[1], y0 = p[2])
}
