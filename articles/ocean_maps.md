# Ocean maps

``` r

library(myriahedral)
library(tmap)
data(World, metro, World_rivers)
```

*For whom? Your data are about the oceans, e.g. currents, shipping
routes or animal tracks.*

In most world maps, the land is in the middle, and the oceans are cut
into pieces at the edges of the map. A myriahedral projection can do the
opposite: keep the oceans intact, and cut the land. This article shows
how to make such a map with **tmap** (see the article [World
maps](https://10mapz.com/myriahedral/articles/world_maps.md) for maps of
the land).

## The net

With `mh_weights("ocean")`, the cuts run through the land. A larger
`heal = 0.5` closes most of the slits, in this case the slits that run
from the coasts into the oceans, without adding area (see
[Healing](https://10mapz.com/myriahedral/articles/custom_nets.html#healing)).
The `center` is in the Western Pacific, and a small `angle` makes the
map fit a landscape page:

``` r

net = mh_net(weights = "ocean", center = c(120, -10), angle = 7, heal = 0.5)
tm_shape(World) +
    tm_polygons(fill = "#F5EAC8", col = NULL) +
    tm_crs(net) +
    tm_layout(earth_boundary = TRUE, earth_boundary.color = "#4A84B8", bg.color = "#4A84B8", frame = FALSE)
```

![](ocean_maps_files/figure-html/net-1.png)

All oceans are connected in one piece. The Pacific is on the right, the
Atlantic on the left, and the Indian Ocean in between, at the top. The
land is cut in many pieces along the edges of the map.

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

The map is as wide as the page, with its height following from the shape
of the net, and the legends in empty spaces inside the map:

``` r

b = sf::st_bbox(mh_outline(net))
asp = unname((b["ymax"] - b["ymin"]) / (b["xmax"] - b["xmin"]))
```

``` r

tm_shape(ocean) +
    tm_polygons(fill = "distance", col = NULL,
                fill.scale = tm_scale_continuous(values = "brewer.blues"),
                fill.legend = tm_legend("Distance to the coast (km)", position = tm_pos_in("left", "top"),
                                       orientation = "landscape", width = 22)) +
tm_shape(World) +
    tm_polygons(fill = "#F5EAC8", col = "grey75", lwd = 0.5) +
tm_shape(coastal) +
    tm_bubbles(size = "pop2020", fill = "#C0392B", col = "white",
               size.legend = tm_legend("Coastal cities (2020)", position = tm_pos_in(0.55, 0.99), orientation = "landscape")) +
tm_shape(oceans) +
    tm_text("name", size = 0.8, col = "grey20", fontface = "italic") +
    tm_crs(net) +
    tm_layout(earth_boundary = TRUE, earth_boundary.color = "grey75", frame = FALSE,
              outer.margins = 0, inner.margins = 0)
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
    tm_layout(earth_boundary = TRUE, earth_boundary.color = "#DCEAF5", bg.color = "#DCEAF5", frame = FALSE,
              outer.margins = 0, inner.margins = 0)
```

![](ocean_maps_files/figure-html/rivers-1.png)

## Whale tracks

Satellite tags show how whales travel through the oceans. The file
`whales.rds` (next to this article in the package repository) contains
tracks from three studies in the [Movebank Data
Repository](https://datarepository.movebank.org), all public domain
(CC0):

- blue whales in the Eastern North Pacific, 1993–2008 ([Mate et al.,
  2019](https://doi.org/10.5441/001/1.5ph88fk2));
- humpback whales of Australia’s east coast, 2008–2011 ([Andrews-Goff et
  al., 2023](https://doi.org/10.5441/001/1.294));
- Antarctic blue whales in the east Antarctic sector of the Southern
  Ocean, 2013 ([Andrews-Goff et al.,
  2022](https://doi.org/10.5441/001/1.vr276ns3)).

The script `data-raw/whales.R` downloads the data and reduces them to
one location per whale per day, after removing the less accurate
locations. A track is split where a whale has not been located for more
than 5 days.

``` r

whales = readRDS("whales.rds")
table(whales$species)
#> 
#>     Blue whale Humpback whale 
#>            287             51
```

``` r

map_whales = function(net, legend_pos = tm_pos_in("left", "top")) {
    tm_shape(World) +
        tm_polygons(fill = "#F5EAC8", col = NULL) +
    tm_shape(whales) +
        tm_lines(col = "species", lwd = 1.2,
                 col.scale = tm_scale_categorical(values = c("#1B3A6B", "#D95F02")),
                 col.legend = tm_legend("Whale tracks", position = legend_pos)) +
        tm_crs(net) +
        tm_layout(earth_boundary = TRUE, earth_boundary.color = "#DCEAF5", bg.color = "#DCEAF5", frame = FALSE,
                  outer.margins = 0, inner.margins = 0)
}
map_whales(net)
```

![](ocean_maps_files/figure-html/whales_map-1.png)

The blue whales feed off California in summer and autumn, and migrate
south to the Gulf of California and the Costa Rica Dome, an upwelling
area in the open ocean. The humpback whales migrate between their
breeding grounds along the coast of Queensland and their feeding grounds
near Antarctica.

Although the oceans are kept intact, the cuts that run from the land
into the oceans can still cross the tracks.
[`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md)
measures this, for an area of 150 km around the tracks:

``` r

zone = sf::st_as_sfc(s2::s2_buffer_cells(s2::s2_union_agg(sf::st_geometry(whales)), 150e3, max_cells = 2000))
mh_cuts(zone, net)
#>   cut_length split area_ratio angle_dist
#> 1   3411.243  TRUE   1.004203   1.959815
```

With `mh_weights(protect = zone)`, the cuts avoid this area. This
changes the cuts, and therefore the shape of the net; `angle` is chosen
again to fit the page:

``` r

net2 = mh_net(weights = mh_weights("ocean", protect = zone), center = c(120, -10), angle = 130, heal = 0.5)
mh_cuts(zone, net2)
#>   cut_length split area_ratio angle_dist
#> 1          0 FALSE   1.002346   4.147004
b2 = sf::st_bbox(mh_outline(net2))
asp2 = unname((b2["ymax"] - b2["ymin"]) / (b2["xmax"] - b2["xmin"]))
```

``` r

map_whales(net2, tm_pos_in("left", "bottom"))
```

![](ocean_maps_files/figure-html/whales_map2-1.png)

To check how far the cuts run through the land, use
[`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md) with
polygons on land, e.g. the countries, as in the article [Design your own
net](https://10mapz.com/myriahedral/articles/custom_nets.html#which-countries-are-cut).
In an ocean map, most countries are cut. A few countries of interest can
be kept intact with `mh_weights(protect = )`: the cuts through them are
glued.
