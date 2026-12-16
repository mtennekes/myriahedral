# Unfold spatial objects

Unfolds spatial objects with a myriahedral net. The result has planar
coordinates (in meters) in a local crs that belongs to the net.

## Usage

``` r
mh_unfold(x, net, t = 1, tilt = 50)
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

## Value

An object of the same class as `x`.

## Details

Features are clipped by the faces of the net. Polygons and lines that
are cut are returned as multi-polygons and multi-lines. Features are
kept, also when they are empty (which should not occur for valid input).

With `t < 1`, spatial objects are placed on the polyhedron while it is
unfolded (as in
[`mh_plot_fold()`](https://10mapz.com/myriahedral/reference/mh_plot_fold.md)),
viewed from the same direction. Only the parts on faces that are facing
the viewer are returned. This can be used to animate the unfolding.

## Examples

``` r
nc = sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
net = mh_net(mh_mesh(level = 3))
nc_unfolded = mh_unfold(nc, net)
plot(mh_outline(net), col = "lightblue", border = NA)
plot(sf::st_geometry(nc_unfolded), add = TRUE)
```
