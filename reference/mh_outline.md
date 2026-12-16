# Outline and graticules of a myriahedral net

`mh_outline()` returns the outline of a net: the whole earth, unfolded.
`mh_graticule()` returns unfolded graticules.

## Usage

``` r
mh_outline(net)

mh_graticule(net, step = 30)
```

## Arguments

- net:

  A myriahedral net, see
  [`mh_net()`](https://mtennekes.github.io/myriahedral/reference/mh_net.md).

- step:

  Distance (in degrees) between graticule lines.

## Value

An `sfc` object (`mh_outline()`) or an `sf` object with the variables
`type` (`"meridian"` or `"parallel"`) and `degree` (`mh_graticule()`).
