# Nets for world maps of countries

`mh_net_world()` creates a net that is optimized for thematic world
maps, such as choropleths: no country is split, the areas are almost
right, and there is an empty corner for the legend.

## Usage

``` r
mh_net_world(
  layout = c("bering", "africa", "americas", "pacific", "north_atlantic"),
  legend = NULL,
  page = c("landscape", "portrait"),
  angle = NULL,
  heal = 0.1,
  land_only = FALSE
)
```

## Arguments

- layout:

  How the continents are connected: one of `"bering"`, `"africa"`,
  `"americas"`, `"pacific"`, and `"north_atlantic"`. See details.

- legend:

  Corner that is kept empty for the legend: `"bottomleft"`, `"topleft"`,
  `"topright"`, or `"bottomright"`. By default, it depends on the layout
  (`"bottomleft"` for `"bering"`) and on `land_only`.

- page:

  Orientation of the map: `"landscape"` or `"portrait"`.

- angle:

  Rotation of the net (counterclockwise, in degrees), see
  [`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md). If
  specified, `legend`, `page` and `land_only` are ignored.

- heal:

  See [`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md).
  With higher values, there are fewer narrow slits in the oceans, but
  the areas of the countries are less accurate.

- land_only:

  Should the net be rotated for a map of the land only, so without the
  ocean? See details.

## Value

An object of class `mh_net`.

## Details

The layouts differ in the way the continents are connected:

- `"bering"`: America is attached to Russia, at the Bering Strait. All
  continents except Antarctica and Australia are connected via land.

- `"africa"`: South America is attached to West Africa. This resembles a
  conventional world map, with Africa and Europe in the middle.

- `"americas"`: as `"africa"`, but Australia is attached to South
  America, so that the Americas are in the middle.

- `"pacific"`: South America is attached to New Guinea, so that Oceania
  is in the middle.

- `"north_atlantic"`: North America is attached to Europe, via
  Greenland.

In all layouts, Europe and Africa are cut apart in the Mediterranean
Sea, from the Strait of Gibraltar to the sea near Egypt. Without this
cut, the countries in the southwest of Europe are inflated. The mesh is
rotated such that one of its edges runs through the Strait of Gibraltar,
so it cannot be changed.

The net is rotated such that the map is as large as possible on the
page, given that there is space for a legend in the corner `legend`.
North can therefore be in any direction. By default, the corner is used
for which the continents in the middle are more or less upright.

With `land_only = TRUE`, only the land has to fit on the page, instead
of the whole net. Antarctica and the French Southern Territories (remote
islands without a permanent population) are not taken into account. The
land is then much larger, provided that the map is drawn without the
ocean and without these two areas. The net is only rotated differently:
the cuts and the shapes of the countries are the same.

Use [`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md)
to check the distortion of the countries. See the articles "World maps"
and "Design your own net" on the package website for examples.

## Examples

``` r
# \donttest{
net = mh_net_world()
plot(net)


# portrait, with space for the legend in the top left corner
plot(mh_net_world(legend = "topleft", page = "portrait"))


# rotated for a map without the ocean
net_land = mh_net_world(land_only = TRUE)
plot(mh_unfold(mh_land, net_land))


# another layout
plot(mh_net_world("africa"))

# }
```
