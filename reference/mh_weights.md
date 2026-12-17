# Edge weights of a myriahedral net

Specifies the weights of the mesh edges. Edges with high weights are
kept (folded), edges with low weights are cut.

## Usage

``` r
mh_weights(
  type = "land",
  land = NULL,
  decay = 1500000,
  fun = NULL,
  protect = NULL
)
```

## Arguments

- type:

  One of `"land"`, `"ocean"`, and `"custom"`. See details.

- land:

  Land polygons (an `sf` or `sfc` object). By default,
  [mh_land](https://10mapz.com/myriahedral/reference/mh_land.md).

- decay:

  Distance (in meters) used for the distance to the coast terms.

- fun:

  Function that computes the weights for `type = "custom"`.

- protect:

  Polygons (an `sf` or `sfc` object) that should not be cut, if
  possible. See details.

## Value

An object of class `mh_weights`.

## Details

- `"land"` keeps the land intact: edges are weighted by the fraction
  that lies on land, plus a term that increases with the distance to the
  coast for edges on land (so that the unavoidable slits stay short) and
  decreases with the distance to the coast for edges on sea (so that
  cuts are placed far from the coast).

- `"ocean"` keeps the oceans intact, in the same way.

- `"custom"`: `fun` is a function that takes a data frame with the
  columns `lon1`, `lat1`, `lon2`, and `lat2` (one row per edge) and
  returns the weights.

With `protect`, cuts through the given polygons (e.g. a few countries)
are avoided even more: their edges get an extra weight, so the cuts are
routed around them where possible. The short slits that every vertex
needs still enter these polygons, but they stay narrow, so that they are
usually healed. Use
[`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md) to
check the result.

Planned (not available yet): weights for graticule meshes that result in
polyconic, cylindric, and azimuthal layouts.
