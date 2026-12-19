# Whale tracks for the article "Ocean maps" (vignettes/whales.rds; not part of the package).
#
# Satellite tracks from the Movebank Data Repository, all under CC0 1.0 (public domain):
# - Mate BR, Palacios DM, Irvine LM, Follett TM (2019). Data from: Behavioural estimation of blue whale
#   movements in the Northeast Pacific from state-space model analysis of satellite tracks.
#   https://doi.org/10.5441/001/1.5ph88fk2
# - Andrews-Goff V, Gales N, Childerhouse SJ, Laverick SM, Polanowski AM, Double MC (2023). Data from:
#   Australia's east coast humpback whales: satellite tag derived movements on breeding grounds, feeding
#   grounds and along the northern and southern migration. https://doi.org/10.5441/001/1.294
# - Andrews-Goff V, Bell EM, Miller BS, Wotherspoon SJ, Double MC (2022). Data from: Deployment details for
#   satellite tags deployed on Antarctic blue whales during the Antarctic blue whale voyage 2013, Ver. 2.
#   https://doi.org/10.5441/001/1.vr276ns3
#
# Processing: the locations that are not marked as outliers (for the humpback whales: the state-space
# model estimates), and for the raw Argos data only the better location classes (3, 2, 1) and GPS. Per
# whale, one location per day (the median), without spikes (see below), and a track is split where there
# are no locations for more than 5 days.

files = c(
	blue_nep = "bab61b80-771a-4568-bfb4-41ff356ee8c6",  # Blue whales Eastern North Pacific 1993-2008 - Argos Data.csv
	humpback = "aca1254b-7574-4677-a4d0-5fc23415859f",  # Movements of Australia's east coast humpback whales.csv
	blue_ant = "2c398911-0b86-466d-a6d5-8da2d9ca9c18")  # Antarctic blue whales east Antarctic sector of the Southern Ocean.csv

read_movebank = function(id) {
	f = tempfile(fileext = ".csv")
	utils::download.file(paste0("https://datarepository.movebank.org/server/api/core/bitstreams/", id, "/content"), f, mode = "wb", quiet = TRUE)
	utils::read.csv(f, check.names = FALSE)
}

tracks = do.call(rbind, lapply(names(files), function(nm) {
	x = read_movebank(files[nm])
	x = x[x$visible %in% c(TRUE, "true") & !is.na(x[["location-long"]]) & !is.na(x[["location-lat"]]), ]
	x = if (nm == "humpback") x[x$modelled %in% c(TRUE, "true"), ] else
		x[x[["argos:lc"]] %in% c("1", "2", "3") | x[["sensor-type"]] == "gps", ]
	data.frame(dataset = nm,
			   species = ifelse(x[["individual-taxon-canonical-name"]] == "Megaptera novaeangliae", "Humpback whale", "Blue whale"),
			   id = paste(nm, x[["individual-local-identifier"]]),
			   date = as.Date(substr(x$timestamp, 1, 10)),
			   lon = x[["location-long"]], lat = x[["location-lat"]])
}))

# one location per whale per day; longitudes are averaged around the first one (dateline)
tracks = tracks[order(tracks$id, tracks$date), ]
daily = do.call(rbind, lapply(split(tracks, list(tracks$id, tracks$date), drop = TRUE), function(d) {
	lon = d$lon[1] + ((d$lon - d$lon[1] + 180) %% 360 - 180)
	data.frame(d[1, c("dataset", "species", "id", "date")], lon = (stats::median(lon) + 180) %% 360 - 180, lat = stats::median(d$lat))
}))
daily = daily[order(daily$id, daily$date), ]

# remove spikes: locations that are reached from the previous location and left to the next one at more
# than 250 km per day (blue and humpback whales travel up to about 150 km per day)
spikes = function(d) {
	n = nrow(d)
	if (n < 3) return(rep(FALSE, n))
	p = s2::s2_lnglat(d$lon, d$lat)
	v = as.numeric(s2::s2_distance(p[-n], p[-1])) / 1000 / pmax(as.numeric(diff(d$date)), 1)
	c(FALSE, v[-(n - 1)] > 250 & v[-1] > 250, FALSE)
}
repeat {
	out = unlist(lapply(split(daily, factor(daily$id, levels = unique(daily$id))), spikes))
	if (!any(out)) break
	daily = daily[!out, ]
}

# split tracks at gaps of more than 5 days, and keep segments of at least 2 days
daily$segment = paste(daily$id, stats::ave(as.numeric(daily$date), daily$id, FUN = function(d) cumsum(c(1, diff(d) > 5))))
segs = split(daily, daily$segment)
segs = segs[vapply(segs, nrow, integer(1)) >= 2]

whales = sf::st_sf(
	species = vapply(segs, function(s) s$species[1], character(1)),
	id = vapply(segs, function(s) s$id[1], character(1)),
	start = do.call(c, lapply(segs, function(s) s$date[1])),
	end = do.call(c, lapply(segs, function(s) s$date[nrow(s)])),
	geometry = sf::st_sfc(lapply(segs, function(s) sf::st_linestring(cbind(s$lon, s$lat))), crs = 4326))
rownames(whales) = NULL

saveRDS(whales, "vignettes/whales.rds", compress = "xz")
