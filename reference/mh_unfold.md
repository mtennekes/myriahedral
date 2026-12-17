# Unfold spatial objects

Unfolds spatial objects with a myriahedral net. The result has planar
coordinates (in meters) in a local crs that belongs to the net.

## Usage

``` r
mh_unfold(x, net, t = 1, tilt = 50, side = c("front", "inside", "both"))
```

## Arguments

- x:

  An `sf` or `sfc` object, with a crs.

- net:

  A myriahedral net, see
  [`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md).

- t:

  Stage of the unfolding: from `0` (the polyhedron) to `1` (the net).

- tilt:

  Tilt (in degrees) of the view at `t = 0`, see
  [`mh_plot_fold()`](https://10mapz.com/myriahedral/reference/mh_plot_fold.md).

- side:

  Which side of the faces, when `t < 1`: `"front"` (the outside of the
  polyhedron, which faces the viewer), `"inside"` (faces that are turned
  away, seen from the inside), or `"both"`.

## Value

An object of the same class as `x`.

## Details

Features are clipped by the faces of the net. Polygons and lines that
are cut are returned as multi-polygons and multi-lines. Features are
kept, also when they are empty (which should not occur for valid input).

With `t < 1`, spatial objects are placed on the polyhedron while it is
unfolded (as in
[`mh_plot_fold()`](https://10mapz.com/myriahedral/reference/mh_plot_fold.md)),
viewed from the same direction. Only the visible parts are returned:
parts that are hidden behind other faces are removed. By default, only
the parts on the outside of the faces are returned. With
`side = "inside"`, the parts on faces that are seen from the inside
(mirrored) are returned instead, and with `side = "both"`, all visible
parts. The inside can be made darker with an overlay of
`mh_outline(net, t, side = "inside")`. This can be used to animate the
unfolding.

## Examples

``` r
nc = sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
net = mh_net(mh_mesh(level = 3))
nc_unfolded = mh_unfold(nc, net)
plot(mh_outline(net), col = "lightblue", border = NA)
plot(sf::st_geometry(nc_unfolded), add = TRUE)
```
