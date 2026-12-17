# tmap integration: a net can be used as crs in tmap::tm_crs() and tmap::tm_shape().
# tmap calls the generic tmap::as_tmap_crs() on the crs argument; this method is
# registered when tmap is loaded (see zzz.R), so tmap is only suggested.
as_tmap_crs.mh_net = function(x, ...) {
	# getExportedValue: tmap_crs_custom is only available in tmap >= 4.5
	tmap_crs_custom = getExportedValue("tmap", "tmap_crs_custom")
	args = list(
		fun = function(g) unfold_sfc(g, x),
		name = x$name,
		boundary = x$outline,
		data = x,
		crs = x$crs)
	# the unfolding can be animated with tm_crs(animate = TRUE)
	if ("transition" %in% names(formals(tmap_crs_custom))) {
		args$transition = function(t) {
			if (t >= 1) return(do.call(tmap_crs_custom, args[setdiff(names(args), "transition")]))
			# both sides of the faces are shown when tmap can shade the inside (the
			# argument back of tmap_crs_custom; see the earth_back options of tm_layout)
			has_back = "back" %in% names(formals(tmap_crs_custom))
			side = if (has_back) "both" else "front"
			ft = fold_tf(x, t, tilt = 50)
			targs = list(
				fun = function(g) unfold_sfc(g, x, ft = ft, side = side),
				name = x$name,
				boundary = fold_outline(x, t, tilt = 50, ft = ft, side = side),
				data = x,
				crs = x$crs)
			if (has_back) targs$back = fold_outline(x, t, tilt = 50, ft = ft, side = "inside")
			do.call(tmap_crs_custom, targs)
		}
	}
	do.call(tmap_crs_custom, args)
}

# a mesh or weights object: use it in a net with the default other components
as_tmap_crs.mh_mesh = function(x, ...) {
	as_tmap_crs.mh_net(mh_net(mesh = x))
}

as_tmap_crs.mh_weights = function(x, ...) {
	as_tmap_crs.mh_net(mh_net(weights = x))
}
