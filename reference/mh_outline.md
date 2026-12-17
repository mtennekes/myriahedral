# Outline and graticules of a myriahedral net

`mh_outline()` returns the outline of a net: the whole earth, unfolded.
With `t < 1`, it returns the visible part of the polyhedron, seen from
`side` (see
[`mh_unfold()`](https://10mapz.com/myriahedral/reference/mh_unfold.md)).
`mh_graticule()` returns unfolded graticules.

## Usage

``` r
mh_outline(net, t = 1, tilt = 50, side = c("front", "inside", "both"))

mh_graticule(
  net,
  step = 30,
  t = 1,
  tilt = 50,
  side = c("front", "inside", "both")
)
```

## Arguments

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

- step:

  Distance (in degrees) between graticule lines.

## Value

An `sfc` object (`mh_outline()`) or an `sf` object with the variables
`type` (`"meridian"` or `"parallel"`) and `degree` (`mh_graticule()`).
