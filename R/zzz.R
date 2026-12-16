.onLoad = function(libname, pkgname) {
	register_s3("tmap", "as_tmap_crs", "mh_net", as_tmap_crs.mh_net)
	register_s3("tmap", "as_tmap_crs", "mh_mesh", as_tmap_crs.mh_mesh)
	register_s3("tmap", "as_tmap_crs", "mh_weights", as_tmap_crs.mh_weights)
}

# register an S3 method for a generic of a suggested package, now (if the package
# is loaded) or as soon as it is loaded
register_s3 = function(pkg, generic, class, fun) {
	register = function(...) {
		ns = asNamespace(pkg)
		if (exists(generic, envir = ns, inherits = FALSE)) {
			registerS3method(generic, class, fun, envir = ns)
		}
	}
	if (isNamespaceLoaded(pkg)) register()
	setHook(packageEvent(pkg, "onLoad"), register)
	invisible()
}
