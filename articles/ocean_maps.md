# Ocean maps

``` r

library(myriahedral)
library(tmap)
data(World, metro, World_rivers)
```

In most world maps, the land is in the middle, and the oceans are cut
into pieces at the edges of the map. A myriahedral projection can do the
opposite: keep the oceans intact, and cut the land. This vignette shows
how to make such a map (see the vignette “Thematic world maps” for maps
of the land).

## The net

With `mh_weights("ocean")`, the cuts run through the land. As in maps of
the land, a `heal` value of `0.5` closes most of the slits: in this case
the slits that run from the coasts into the oceans. The filling adds a
little area to the oceans near these slits (see the vignette “Thematic
world maps”), which is negligible at this scale. The `center` is in the
Western Pacific, and a small `angle` makes the map fit a landscape page:

``` r

net = mh_net(weights = "ocean", center = c(120, -10), angle = 7, heal = 0.5)
plot(net)
```

![](ocean_maps_files/figure-html/net-1.png)

All oceans are connected in one piece. The Pacific is in the middle,
with the Indian Ocean below it, and the Atlantic on both sides. The land
is cut in many pieces along the edges of the map.

## Data on the oceans

The **tmap** package does not contain data on the oceans, so we compute
a simple variable ourselves: the distance to the nearest coast. The
oceans are divided into cells of 3 by 3 degrees, and for each cell, the
distance between its center and the nearest coast of the `World`
countries is computed. Note that small islands are not included in
`World`, so in parts of the Pacific the actual distance to land is
smaller.

``` r

grid = sf::st_make_grid(sf::st_as_sfc(sf::st_bbox(c(xmin = -180, ymin = -78, xmax = 180, ymax = 84), crs = 4326)),
                        cellsize = 3)
xy = sf::st_coordinates(sf::st_centroid(sf::st_set_crs(grid, NA)))
centers = s2::s2_lnglat(xy[, 1], xy[, 2])

land = s2::s2_union_agg(s2::s2_rebuild(s2::as_s2_geography(sf::st_geometry(World), check = FALSE)))
coast = s2::s2_boundary(s2::s2_simplify(land, tolerance = 5000))
at_sea = lengths(s2::s2_intersects_matrix(centers, land)) == 0

ocean = sf::st_sf(distance = s2::s2_distance(centers[at_sea], coast) / 1000, geometry = grid[at_sea])
```

The coastal cities: the cities in `metro` that are within 50 km of the
coast.

``` r

metro$coast = s2::s2_distance(s2::as_s2_geography(sf::st_geometry(metro)), coast) / 1000
coastal = metro[metro$coast < 50, ]
nrow(coastal)
#> [1] 159
```

And labels for the oceans:

``` r

oceans = sf::st_as_sf(data.frame(
    name = c("Pacific Ocean", "Atlantic Ocean", "Indian Ocean", "Southern Ocean", "Arctic Ocean"),
    lon = c(-150, -35, 80, 30, 0), lat = c(5, 10, -20, -60, 85)), coords = c("lon", "lat"), crs = 4326)
```

## The map

``` r

tm_shape(ocean) +
    tm_polygons(fill = "distance", col = NULL,
                fill.scale = tm_scale_continuous(values = "brewer.blues"),
                fill.legend = tm_legend("Distance to the coast (km)")) +
tm_shape(World) +
    tm_polygons(fill = "#F5EAC8", col = "grey75", lwd = 0.5) +
tm_shape(coastal) +
    tm_bubbles(size = "pop2020", fill = "#C0392B", col = "white",
               size.legend = tm_legend("Coastal cities (2020)")) +
tm_shape(oceans) +
    tm_text("name", size = 0.8, col = "grey20", fontface = "italic") +
    tm_crs(net) +
    tm_layout(earth_boundary = TRUE, earth_boundary.color = "grey75", frame = FALSE,
              legend.position = tm_pos_out("right", "center"))
#> [plot mode] legend/component: Some components or legends are too "high" and are
#> therefore rescaled.
#> ℹ Set the tmap option `component.autoscale = FALSE` to disable rescaling.
```

![](ocean_maps_files/figure-html/map-1.png)

The most remote parts of the oceans are in the South Pacific. Since
small islands are not included in `World`, the distances there are
overestimated: the actual most remote point of the oceans, Point Nemo,
is about 2700 km from the nearest land.

## Rivers

In an ocean map, the land is cut, so data on land are cut as well. The
rivers of `World_rivers` show this: they are interrupted where the cuts
cross them. Still, they give an impression of where the rivers flow into
the oceans:

``` r

tm_shape(World) +
    tm_polygons(fill = "#F5EAC8", col = NULL) +
tm_shape(World_rivers) +
    tm_lines(col = "#4A84B8", lwd = 0.6) +
    tm_crs(net) +
    tm_layout(earth_boundary = TRUE, earth_boundary.color = "#DCEAF5", bg.color = "#DCEAF5", frame = FALSE)
```

![](ocean_maps_files/figure-html/rivers-1.png)

To check how far the cuts run through the land, use
[`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md) with
polygons on land, e.g. the countries, as in the vignette “Thematic world
maps”. In an ocean map, most countries are cut, so this is only useful
for a few countries of interest.
