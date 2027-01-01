# Creates vignettes/life_exp.mp4: the animated map in the article "World maps".
# It shows the same as
#
#   tm_crs(mh_net_world(land_only = TRUE), animate = TRUE) +
#     tm_animate_fast(nframes = 60, fps = 24, play = "pingpong")
#
# but since this net has many faces (20480), each frame takes a while. Therefore, the
# frames are created in parallel, and the video is stored next to the article.
# Run this script again when mh_net_world() or the unfolding is changed:
#
#   Rscript data-raw/life_exp_video.R

pkgload::load_all(quiet = TRUE)
library(tmap)
data(World)

nframes = 60
fps = 24
width = 1600
cores = max(1, min(6, parallel::detectCores() - 2))

net = mh_net_world(land_only = TRUE)
b = sf::st_bbox(mh_outline(net))
height = 2 * round(width * (b[["ymax"]] - b[["ymin"]]) / (b[["xmax"]] - b[["xmin"]]) / 2)

earth = sf::st_make_grid(sf::st_as_sfc(sf::st_bbox(c(xmin = -180, ymin = -90, xmax = 180, ymax = 90), crs = 4326)),
						 cellsize = 30)
borders = sf::st_cast(sf::st_geometry(World), "MULTILINESTRING")
pal = tm_scale_intervals(values = "cols4all.pu_gn_div")

map = function(crs) {
	tm_shape(earth) +
		tm_polygons(fill = "#DCEAF5", col = "#DCEAF5") +
	tm_shape(World) +
		tm_polygons(fill = "life_exp", col = "life_exp", fill.scale = pal, col.scale = pal,
					fill.legend = tm_legend("Life expectancy", position = tm_pos_in("left", "bottom")),
					col.legend = tm_legend_combine("fill")) +
	tm_shape(borders) +
		tm_lines(col = "grey30", lwd = 0.5) +
		tm_crs(crs) +
		tm_layout(asp = width / height, earth_boundary = FALSE, bg.color = "white", frame = FALSE, outer.margins = 0, inner.margins = 0)
}

# the stages of the unfolding, eased as in tmap
s = seq(0, 1, length.out = nframes)
t = ifelse(s < 0.5, 4 * s^3, 1 - (2 - 2 * s)^3 / 2)
crs = getExportedValue("tmap", "as_tmap_crs")(net)

dir = tempfile("frames")
dir.create(dir)
files = file.path(dir, sprintf("frame%03d.png", seq_len(nframes)))
res = parallel::mclapply(seq_len(nframes), function(i) {
	suppressMessages(tmap_save(map(crs$transition(t[i])), files[i], width = width, height = height, dpi = 150))
	TRUE
}, mc.cores = cores, mc.preschedule = FALSE)
stopifnot(all(vapply(res, isTRUE, logical(1))), all(file.exists(files)))

# unfold, hold the map for a second, and fold back
av::av_encode_video(c(files, rep(files[nframes], fps), rev(files)), "vignettes/life_exp.mp4", framerate = fps,
					vfilter = "format=yuv420p", verbose = FALSE)
