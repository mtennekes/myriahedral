# Plot a myriahedral net while it is unfolded

Shows how the polyhedron, with the earth projected on its faces, is
unfolded in the plane. The faces are rotated around the edges that
connect them to their parent in the tree (the edges that are not cut),
starting from the polyhedron (`t = 0`) and ending with the flat net
(`t = 1`).

## Usage

``` r
mh_plot_fold(
  net,
  t = 0.5,
  tilt = 50,
  land = NULL,
  col_land = "#F5EAC8",
  col_ocean = "#4A84B8",
  col_land_inside = darken(col_land),
  col_ocean_inside = darken(col_ocean),
  col_edges = "grey30",
  col_cuts = NA,
  main = NULL
)
```

## Arguments

- net:

  A myriahedral net, see
  [`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md).

- t:

  Stage of the unfolding: from `0` (the polyhedron) to `1` (the net).

- tilt:

  Tilt (in degrees) of the view at `t = 0`.

- land:

  Land polygons, by default
  [mh_land](https://10mapz.com/myriahedral/reference/mh_land.md).

- col_land, col_ocean:

  Colors of land and ocean (the faces).

- col_land_inside, col_ocean_inside:

  Colors of land and ocean on the inside of the faces, which are seen
  (mirrored) while the faces are turned away from the viewer. By
  default, darker versions of `col_land` and `col_ocean`.

- col_edges:

  Color of the edges of the faces. Use `NA` to omit them.

- col_cuts:

  Color of the edges that are cut. By default (`NA`), these are drawn
  like the other edges.

- main:

  Title.

## Value

`NULL` (invisibly). Called for its side effect: a plot.

## Details

The polyhedron is viewed from a direction that is tilted from the center
face (see the `center` argument of
[`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md)).
During the unfolding, the view turns toward the center face, so that the
flat net is seen from above, with the center face north up. With
`t = 0`, use `tilt = 0` to view the polyhedron from the center face, and
`tilt = 180` to view it from the opposite side. The gaps of filled slits
(`heal_method = "fill"`) are not drawn, so these slits remain visible.
In a relaxed net (the default), the faces are deformed gradually, so
that the glued slits close at the end of the unfolding.

## Examples

``` r
net = mh_net(mh_mesh("cube", level = 0), center = c(0, 0))
oldpar = par(mfrow = c(1, 3))
for (t in c(0, 0.5, 1)) mh_plot_fold(net, t = t)

par(oldpar)
```
