# Cuts through spatial features

`mh_cuts()` returns how far the cuts of a net run through each polygon,
e.g. each country. Only the cuts that remain open in the unfolded net
are counted: slits that are healed (see `heal` in
[`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md)) are
closed, so they do not split anything. A feature is considered to be
split when an open cut runs through it for more than `tolerance`
kilometers. Such a feature is interrupted in the unfolded map: it is cut
in two or more pieces, or it has a gap.

## Usage

``` r
mh_cuts(x, net, tolerance = 10)

mh_cut_lines(net)
```

## Arguments

- x:

  An `sf` or `sfc` object with polygons, with a crs.

- net:

  A myriahedral net, see
  [`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md).

- tolerance:

  Length (in km) of the open cuts through a feature below which it is
  not considered to be split. Cuts that only touch a coast line (e.g.
  because of differences in the level of detail) are ignored in this
  way.

## Value

`mh_cuts()`: a data frame with one row per feature and the columns
`cut_length` (the length of the open cuts through the feature, in km),
`split` (`cut_length > tolerance`), `area_ratio` (the area in the
unfolded map divided by the area on the sphere), and `angle_dist` (the
mean angular deformation, in degrees). `mh_cut_lines()`: an `sfc` object
with the open cuts (multilinestring, in WGS84).

## Details

Healing closes a slit by filling the gap between its two sides, which
adds area. For most features this is negligible, but a small feature
that is crossed by a healed slit can be inflated considerably.
Therefore, `area_ratio` gives the area of each feature in the unfolded
map relative to its area on the sphere. Without healing, this ratio is
close to 1 for all features, since the projection is nearly equal-area.

Relaxed healing deforms the faces, so it changes the areas as well as
the shapes. The change in shape is given by `angle_dist`: the maximum
angular deformation (Tissot), averaged over the area of the feature. It
is 0 when all angles are preserved. The distortion of the gnomonic
projection within the faces, which is very small for fine meshes, is not
taken into account.

`mh_cut_lines()` returns the open cuts themselves, on the sphere.

This can be used to compare nets, e.g. with different rotations of the
mesh (see
[`mh_mesh()`](https://10mapz.com/myriahedral/reference/mh_mesh.md)), and
to choose a net in which the features of interest are not split. See the
article "Design your own net" on the package website for an example.

Features that consist of several parts, such as countries with islands
or overseas territories, can also be torn apart along cuts through the
sea. This is not taken into account.

## Examples

``` r
# \donttest{
net = mh_net()
# which countries are split by the cuts?
if (requireNamespace("tmap", quietly = TRUE)) {
  data(World, package = "tmap")
  cuts = mh_cuts(World, net)
  World$name[cuts$split]
}
#> character(0)

plot(mh_land, col = "#F5EAC8", border = NA)
plot(mh_cut_lines(net), col = "#C0392B", add = TRUE)

# }
```
