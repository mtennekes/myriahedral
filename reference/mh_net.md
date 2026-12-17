# Create a myriahedral net

Creates a myriahedral net (van Wijk, 2008): the earth is projected on a
mesh with many faces
([`mh_mesh()`](https://10mapz.com/myriahedral/reference/mh_mesh.md)),
which is cut open along the edges with the lowest weights
([`mh_weights()`](https://10mapz.com/myriahedral/reference/mh_weights.md))
and unfolded in the plane. The net is the map projection: use it to
unfold spatial objects with
[`mh_unfold()`](https://10mapz.com/myriahedral/reference/mh_unfold.md),
or directly as `crs` in **tmap** (see details).

## Usage

``` r
mh_net(
  mesh = mh_mesh(),
  weights = mh_weights(),
  center = c(20, 20),
  angle = 0,
  heal = 0.1
)

# S3 method for class 'mh_net'
plot(x, col_land = "#F5EAC8", col_ocean = "#4A84B8", ...)
```

## Arguments

- mesh:

  The mesh, see
  [`mh_mesh()`](https://10mapz.com/myriahedral/reference/mh_mesh.md). A
  character value is passed on to `mh_mesh(type = )`.

- weights:

  The edge weights, see
  [`mh_weights()`](https://10mapz.com/myriahedral/reference/mh_weights.md).
  A character value is passed on to `mh_weights(type = )`.

- center:

  Longitude and latitude of a point. The face that contains this point
  is placed upright (north up), and the rest of the net is laid out
  around it. This determines the orientation of the map, not the cuts:
  nets with different centers are the same, but rotated.

- angle:

  Rotation of the unfolded net (counterclockwise, in degrees). By
  default, the center face is north up. A rotation can make better use
  of the space of a (landscape) page. Unlike the `rotation` of the mesh
  (see
  [`mh_mesh()`](https://10mapz.com/myriahedral/reference/mh_mesh.md)),
  this does not change the cuts.

- heal:

  Slits with a gap smaller than `heal` times the edge length are closed,
  by filling the gap. Use `0` to disable healing. The filling adds area,
  so a larger value splits fewer features, but small features that are
  crossed by a healed slit are inflated (see
  [`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md)).

- x:

  An `mh_net` object.

- col_land, col_ocean:

  Colors of land and ocean.

- ...:

  Passed on to
  [`sf::plot_sf()`](https://r-spatial.github.io/sf/reference/plot.html).

## Value

An object of class `mh_net`.

## Details

The edges that are cut are chosen with a maximum spanning tree on the
faces: edges with high weights are kept (folded), the others are cut.
Cuts cannot be avoided completely: every vertex of the mesh needs a cut,
so short slits remain, also in the area to keep intact. Slits that are
almost closed (gap smaller than `heal` times the edge length) are healed
when spatial objects are unfolded.

Within each face, the gnomonic projection is used, so area and angle
distortion is small, and decreases with the number of faces.

A net can be used as `crs` in
[`tmap::tm_crs()`](https://r-tmap.github.io/tmap/reference/tm_crs.html)
and
[`tmap::tm_shape()`](https://r-tmap.github.io/tmap/reference/tm_shape.html)
(this requires **tmap** 4.5 or later). All layers, as well as
graticules, are then unfolded with the net:

`tm_shape(World) + tm_polygons() + tm_crs(mh_net())`

With `tm_crs(mh_net(), animate = TRUE)`, the unfolding is animated.

Nets are cached during the session (unless custom land polygons are
used), so calling `mh_net()` repeatedly with the same arguments is fast.

## References

van Wijk, J. J. (2008). Unfolding the Earth: Myriahedral Projections.
*The Cartographic Journal*, 45(1), 32–42.

## Examples

``` r
# continents intact (cuts through the oceans)
net = mh_net()
net
#> Myriahedral net
#>   mesh:    icosahedron level 4 (5120 faces)
#>   weights: land intact
#>   cuts:    2561 of 7680 edges (1961 healed)
#>   center:  20, 20
plot(net)


# oceans intact (cuts through the land)
plot(mh_net(weights = "ocean", center = c(-160, -10)))


# a plain dodecahedron
plot(mh_net(mesh = mh_mesh("dodecahedron", level = 0)))


# \donttest{
# use in tmap (>= 4.5)
if (requireNamespace("tmap", quietly = TRUE) && exists("as_tmap_crs", asNamespace("tmap"))) {
  library(tmap)
  tm_shape(World) +
    tm_polygons("continent") +
    tm_graticules() +
    tm_crs(net) +
    tm_layout(earth_boundary = TRUE, bg.color = "lightblue")
}

# }
```
