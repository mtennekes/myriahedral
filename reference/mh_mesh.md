# Mesh of a myriahedral net

Creates the mesh on which the earth is projected: a polyhedron,
optionally subdivided recursively (each triangle is split into four).

## Usage

``` r
mh_mesh(type = "icosahedron", level = 4, rotation = c(0, 0, 0))
```

## Arguments

- type:

  Polyhedron: one of `"icosahedron"`, `"octahedron"`, `"tetrahedron"`,
  `"cube"`, and `"dodecahedron"`.

- level:

  Subdivision level. The number of faces is multiplied by four for each
  level.

- rotation:

  Rotation of the polyhedron (degrees around the z, y, and x axes).

## Value

An object of class `mh_mesh`.

## Details

Faces of polyhedra that are not triangular (`"cube"` and
`"dodecahedron"`) are split into triangles. At `level = 0`, the edges
inside the original faces are never cut, so the unfolded net consists of
the original squares or pentagons. At higher levels, these triangles are
subdivided.

Planned (not available yet): graticule meshes (cells bounded by
meridians and parallels), other Archimedean solids, and geography
aligned meshes (with edges that follow the coast lines).
