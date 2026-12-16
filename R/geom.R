# Geometric helpers

# mean earth radius (m)
R_EARTH = 6371008.8

ll2xyz = function(lon, lat) {
	lon = lon * pi / 180
	lat = lat * pi / 180
	cbind(cos(lat) * cos(lon), cos(lat) * sin(lon), sin(lat))
}

xyz2ll = function(P) {
	P = P / sqrt(rowSums(P^2))
	cbind(lon = atan2(P[, 2], P[, 1]) * 180 / pi, lat = asin(pmax(-1, pmin(1, P[, 3]))) * 180 / pi)
}

cross3 = function(a, b) {
	c(a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1])
}

normalize = function(a) a / sqrt(sum(a^2))
