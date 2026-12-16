#' Mesh of a myriahedral net
#'
#' Creates the mesh on which the earth is projected: a polyhedron, optionally
#' subdivided recursively (each triangle is split into four).
#'
#' Faces of polyhedra that are not triangular (`"cube"` and `"dodecahedron"`)
#' are split into triangles. At `level = 0`, the edges inside the original
#' faces are never cut, so the unfolded net consists of the original squares or
#' pentagons. At higher levels, these triangles are subdivided.
#'
#' Planned (not available yet): graticule meshes (cells bounded by meridians
#' and parallels), other Archimedean solids, and geography aligned meshes (with
#' edges that follow the coast lines).
#'
#' @param type Polyhedron: one of `"icosahedron"`, `"octahedron"`,
#'   `"tetrahedron"`, `"cube"`, and `"dodecahedron"`.
#' @param level Subdivision level. The number of faces is multiplied by four
#'   for each level.
#' @param rotation Rotation of the polyhedron (degrees around the z, y, and x
#'   axes).
#' @return An object of class `mh_mesh`.
#' @export
mh_mesh = function(type = "icosahedron", level = 4, rotation = c(0, 0, 0)) {
	types = c("icosahedron", "octahedron", "tetrahedron", "cube", "dodecahedron")
	planned = c("graticule", "coastline", "sealine")
	if (type %in% planned) stop("mesh type \"", type, "\" is not implemented yet", call. = FALSE)
	type = match.arg(type, types)
	stopifnot(length(level) == 1, level >= 0, level <= 6, level == round(level), length(rotation) == 3)

	m = switch(type,
			   icosahedron = solid_icosahedron(),
			   octahedron = solid_octahedron(),
			   tetrahedron = solid_tetrahedron(),
			   cube = solid_dual(solid_octahedron()),
			   dodecahedron = solid_dual(solid_icosahedron()))
	for (i in seq_len(level)) m = mesh_subdivide(m)
	m = mesh_rotate(m, rotation)

	nf = nrow(m$F)
	structure(list(V = m$V, F = m$F, internal = m$internal, type = type, level = level, rotation = rotation,
				   key = paste(type, level, paste(rotation, collapse = ",")),
				   label = paste0(type, if (level > 0) paste0(" level ", level))),
			  class = "mh_mesh")
}

#' @export
print.mh_mesh = function(x, ...) {
	cat("Myriahedral mesh: ", x$label, " (", nrow(x$F), " faces)\n", sep = "")
	invisible(x)
}
