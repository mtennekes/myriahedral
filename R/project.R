# Step 5: project spatial objects: clip by the faces, project gnomonically on
# the face planes, and place them with the face transformations

project_face = function(m, tf) {
	if (!nrow(m)) return(m)
	X = ll2xyz(m[, 1], m[, 2])
	# element-wise instead of matrix products, so that equal points (e.g. the first
	# and last point of a ring) give exactly equal results with any BLAS library
	A = tf$A
	s = tf$d / (X[, 1] * tf$n[1] + X[, 2] * tf$n[2] + X[, 3] * tf$n[3])
	x = (X[, 1] * A[1, 1] + X[, 2] * A[1, 2] + X[, 3] * A[1, 3]) * s
	y = (X[, 1] * A[2, 1] + X[, 2] * A[2, 2] + X[, 3] * A[2, 3]) * s
	if (!is.null(tf$b)) {
		x = x + tf$b[1]
		y = y + tf$b[2]
	}
	cbind(x, y, deparse.level = 0) * R_EARTH
}

map_sfg = function(g, fun) {
	if (is.matrix(g)) {
		g[, 1:2] = fun(g[, 1:2, drop = FALSE])
		g
	} else if (is.list(g)) {
		g[] = lapply(g, map_sfg, fun = fun)
		g
	} else {
		if (length(g)) g[1:2] = fun(matrix(g[1:2], nrow = 1))
		g
	}
}

# make sure that the rings of a (multi)polygon are closed exactly: after the
# projection, the first and last point can differ in the last digits (the matrix
# product of BLAS libraries may treat rows differently), which GEOS refuses
close_rings = function(g) {
	close = function(m) {
		if (nrow(m) > 1) m[nrow(m), ] = m[1, ]
		m
	}
	if (inherits(g, "POLYGON")) {
		g[] = lapply(g, close)
	} else if (inherits(g, "MULTIPOLYGON")) {
		g[] = lapply(g, function(p) lapply(p, close))
	}
	g
}

# remove holes smaller than max_area (pinholes left at the tips of healed slits)
fill_pinholes = function(sfc, max_area) {
	fix = function(p) {
		if (length(p) <= 1) return(p)
		holes = p[-1]
		a = vapply(holes, function(h) abs(sum(h[-1, 1] * h[-nrow(h), 2] - h[-nrow(h), 1] * h[-1, 2])) / 2, numeric(1))
		c(p[1], holes[a > max_area])
	}
	sf::st_sfc(lapply(sfc, function(g) {
		if (inherits(g, "POLYGON")) {
			sf::st_polygon(fix(unclass(g)))
		} else if (inherits(g, "MULTIPOLYGON")) {
			sf::st_multipolygon(lapply(unclass(g), fix))
		} else g
	}), crs = sf::st_crs(sfc))
}

# unfold an sfc (any crs) with net u; returns an sfc of the same length (crs of the net)
# ft: a stage of the unfolding (see fold_tf; NULL: the unfolded net), of which the
# parts on the faces seen from side ("front", "inside" or "both") are kept
unfold_sfc = function(x, u, ft = NULL, side = "front") {
	tf = if (is.null(ft)) u$tf else ft$tf
	visible = if (is.null(ft)) NULL else ft$visible & side_ok(ft$inside, side)
	x = sf::st_zm(sf::st_geometry(x))
	if (!is.na(sf::st_crs(x)) && !sf::st_is_longlat(x)) x = sf::st_transform(x, 4326)
	sf::st_crs(x) = NA
	sf::st_crs(x) = 4326
	n = length(x)

	g = s2::as_s2_geography(x, check = FALSE)
	g = s2::s2_rebuild(g)
	dim = s2::s2_dimension(g)

	im = s2::s2_intersects_matrix(g, u$faces)
	if (!is.null(visible)) im = lapply(im, function(i) i[visible[i]])
	fid = rep(seq_len(n), lengths(im))
	face = unlist(im)

	# points: only the first face
	is_pt = dim[fid] == 0
	if (any(is_pt)) {
		dup = is_pt & duplicated(fid)
		fid = fid[!dup]; face = face[!dup]
	}

	pieces = s2::s2_intersection(g[fid], u$faces[face])
	pieces = sf::st_as_sfc(pieces)

	types = c("POINT", "LINESTRING", "POLYGON")
	pieces = lapply(seq_along(pieces), function(i) {
		p = pieces[[i]]
		if (inherits(p, "GEOMETRYCOLLECTION")) {
			p = sf::st_collection_extract(sf::st_sfc(p), types[dim[fid[i]] + 1L], warn = FALSE)
			p = if (length(p)) sf::st_combine(p)[[1]] else sf::st_geometrycollection()
		}
		p = close_rings(map_sfg(p, function(m) project_face(m, tf[[face[i]]])))
		clip_sfg(p, if (is.null(ft)) NULL else ft$clip[[face[i]]])
	})
	# heal narrow slits: fill the gap between the two images of a cut edge
	# (only the part of the edge that lies inside the polygon)
	if (any(dim == 2) && length(u$heal$lines)) {
		ip = which(dim == 2)
		hm = s2::s2_intersects_matrix(g[ip], u$heal$lines)
		hfid = rep(ip, lengths(hm))
		hid = unlist(hm)
		if (!is.null(ft)) {
			ok = ft$hvisible[hid] & side_ok(ft$hinside[hid], side)
			hfid = hfid[ok]; hid = hid[ok]
		}
		if (length(hid)) {
			hl = sf::st_as_sfc(s2::s2_intersection(g[hfid], u$heal$lines[hid]))
			quads = lapply(seq_along(hl), function(i) {
				l = hl[[i]]
				if (inherits(l, "GEOMETRYCOLLECTION")) {
					l = sf::st_collection_extract(sf::st_sfc(l), "LINESTRING", warn = FALSE)
					if (!length(l)) return(sf::st_polygon())
					l = sf::st_combine(l)[[1]]
				}
				segs = if (inherits(l, "LINESTRING")) list(unclass(l)) else if (inherits(l, "MULTILINESTRING")) unclass(l) else list()
				h = hid[i]
				polys = lapply(segs, function(m) {
					if (nrow(m) < 2) return(NULL)
					m = m[c(1, nrow(m)), 1:2, drop = FALSE]
					a = project_face(m, tf[[u$heal$f1[h]]])
					b = project_face(m, tf[[u$heal$f2[h]]])
					list(rbind(a[1, ], a[2, ], b[2, ], b[1, ], a[1, ]))
				})
				polys = polys[!vapply(polys, is.null, logical(1))]
				if (!length(polys)) return(sf::st_polygon())
				q = sf::st_make_valid(sf::st_multipolygon(polys))
				if (is.null(ft)) q else clip_sfg(q, ft$hclip[[h]])
			})
			pieces = c(pieces, quads)
			fid = c(fid, hfid)
		}
	}

	pieces = sf::st_set_precision(sf::st_sfc(pieces), u$precision)

	res = lapply(seq_len(n), function(i) {
		ids = which(fid == i)
		if (!length(ids)) return(sf::st_geometrycollection())
		pi = pieces[ids]
		pi = pi[!sf::st_is_empty(pi)]
		if (!length(pi)) return(sf::st_geometrycollection())
		if (dim[i] == 2) {
			pi = pi[sf::st_dimension(pi) == 2]
			if (!length(pi)) return(sf::st_geometrycollection())
			# while folding, twisted heal quads can make the union fail: make the pieces valid first
			r = tryCatch(sf::st_union(pi), error = function(e) sf::st_union(sf::st_make_valid(pi)))
			# the union can contain lines (collapsed by the precision): keep only the polygons,
			# since casting a geometry collection keeps only its first part
			r = polygonal(r[[1]], min_area = 0)
			if (is.null(r)) return(sf::st_geometrycollection())
			return(r)
		} else if (dim[i] == 1) {
			pi = pi[sf::st_dimension(pi) == 1]
			if (!length(pi)) return(sf::st_geometrycollection())
			r = sf::st_union(pi)
			if (inherits(r[[1]], "GEOMETRYCOLLECTION")) {
				r = suppressWarnings(sf::st_collection_extract(r, "LINESTRING", warn = FALSE))
				if (!length(r)) return(sf::st_geometrycollection())
				r = sf::st_union(r)
			}
			r = sf::st_line_merge(sf::st_cast(r, "MULTILINESTRING"))
		} else {
			r = sf::st_combine(pi)
			if (length(pi) == 1) r = pi
		}
		r[[1]]
	})
	sfc = fill_pinholes(sf::st_sfc(res), u$pinhole)
	if (all(dim == 2)) sfc = sf::st_cast(sfc, "MULTIPOLYGON", warn = FALSE)
	sf::st_crs(sfc) = u$crs
	sfc
}

# the part of sfg p within clip (NULL: no clipping)
clip_sfg = function(p, clip) {
	if (is.null(clip) || sf::st_is_empty(p)) return(p)
	r = tryCatch(sf::st_intersection(p, clip), error = function(e) sf::st_intersection(sf::st_make_valid(p), clip))
	if (inherits(r, "GEOMETRYCOLLECTION")) {
		type = c("POINT", "LINESTRING", "POLYGON")[sf::st_dimension(p) + 1L]
		r = suppressWarnings(sf::st_collection_extract(sf::st_sfc(r), type, warn = FALSE))
		r = if (length(r)) sf::st_combine(r)[[1]] else sf::st_geometrycollection()
	}
	r
}

# outline of the net at stage t of the unfolding: the visible parts of the faces
# and healed slits that are seen from side ("front", "inside" or "both")
fold_outline = function(u, t, tilt, ft = fold_tf(u, t, tilt), side = "front") {
	part = function(poly, clip) if (is.null(clip)) poly else clip
	f = which(ft$visible & side_ok(ft$inside, side))
	h = which(ft$hvisible & side_ok(ft$hinside, side))
	all = sf::st_sfc(c(mapply(part, ft$poly[f], ft$clip[f], SIMPLIFY = FALSE),
					   mapply(part, ft$hpoly[h], ft$hclip[h], SIMPLIFY = FALSE)))
	if (!length(all)) return(sf::st_sfc(sf::st_multipolygon(), crs = u$crs))
	all = sf::st_make_valid(sf::st_set_precision(all, u$precision))
	all = all[sf::st_dimension(all) == 2]
	outline = fill_pinholes(sf::st_union(all), u$pinhole)
	sf::st_crs(outline) = u$crs
	outline
}
