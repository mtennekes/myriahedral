# World maps

*For whom? You want a good world map of countries or cities, without
studying the details of the projection.*

This article contains four ready-to-use world maps. In all of them, no
country is cut, the areas of the countries are almost right, and there
is an empty corner for the legend. Pick one, and replace the data by
your own.

``` r

library(myriahedral)
library(tmap)
data(World, metro)
# without Antarctica and the French Southern Territories
World = World[!World$iso_a3 %in% c("ATA", "ATF"), ]
```

The maps are made with **tmap** (version 4.5 or later). See
[below](#ggplot2) for **ggplot2**.

## Which map?

| Map | Use it for | Net | Legend | Height / width |
|:---|:---|:---|:---|:---|
| [1. Signature](#signature) | An eye-catching map: the continents are connected via land where possible | `mh_net_world(land_only = TRUE)` | bottom left | 0.65 |
| [2. Familiar](#familiar) | Readers who expect a conventional world map, with north up | `mh_net_world("africa", legend = "topright", land_only = TRUE)` | top right | 0.50 |
| [3. Pacific](#pacific) | Asia, Oceania and the Pacific in the middle, with north up | `mh_net_world("pacific", legend = "topleft", land_only = TRUE)` | top left | 0.55 |
| [4. Portrait](#portrait) | A page or poster in portrait format | `mh_net_world(page = "portrait", legend = "topright", land_only = TRUE)` | top right | 1.48 |

With `land_only = TRUE`, the net is rotated such that the land fills the
page. This is meant for maps without the ocean, like these. The last
column is the shape of the map. Use it for the size of the figure,
e.g. `fig.width = 10, fig.height = 6.5` for map 1.

All maps in this section are drawn with this function:

``` r

world_map = function(net, legend) {
    tm_shape(World) +
        tm_polygons(fill = "life_exp", lwd = 0.5,
                    fill.scale = tm_scale_intervals(values = "cols4all.pu_gn_div"),
                    fill.legend = tm_legend("Life expectancy", position = legend)) +
        tm_crs(net) +
        tm_layout(frame = FALSE, outer.margins = 0, inner.margins = 0.01)
}
```

### 1. Signature

``` r

net = mh_net_world(land_only = TRUE)
world_map(net, legend = tm_pos_in("left", "bottom"))
```

![](world_maps_files/figure-html/signature-1.png)

America is attached to Russia at the Bering Strait. North is not up
everywhere: in Asia, it is on the left. See the article [Which way is
up?](https://10mapz.com/myriahedral/articles/which_way_up.md)

### 2. Familiar

``` r

net_africa = mh_net_world("africa", legend = "topright", land_only = TRUE)
world_map(net_africa, legend = tm_pos_in("right", "top"))
```

![](world_maps_files/figure-html/familiar-1.png)

America is attached to Africa, so Africa and Europe are in the middle.
On each continent, north is up, give or take 40 degrees.

### 3. Pacific

``` r

net_pacific = mh_net_world("pacific", legend = "topleft", land_only = TRUE)
world_map(net_pacific, legend = tm_pos_in("left", "top"))
```

![](world_maps_files/figure-html/pacific-1.png)

America is attached to New Guinea, and placed on the right. Here too,
north is up, give or take 40 degrees. The price is the empty space of
the Pacific Ocean, so the countries are a bit smaller.

### 4. Portrait

``` r

net_portrait = mh_net_world(page = "portrait", legend = "topright", land_only = TRUE)
world_map(net_portrait, legend = tm_pos_in("right", "top"))
```

![](world_maps_files/figure-html/portrait-1.png)

This is map 1, rotated. North is up in Asia, Africa and Australia, while
America is upside down.

## Cities

Other map layers work in the same way. The largest cities of the world:

``` r

tm_shape(World) +
    tm_polygons(fill = "grey92", col = "grey70") +
tm_shape(metro) +
    tm_bubbles(size = "pop2020", fill = "#C0392B", col = "white",
               size.legend = tm_legend("Population (2020)", position = tm_pos_in("left", "bottom"))) +
    tm_crs(net) +
    tm_layout(frame = FALSE, outer.margins = 0, inner.margins = 0.01)
```

![](world_maps_files/figure-html/metro-1.png)

## With the ocean

To show the ocean, omit `land_only`, and draw the boundary of the earth.
The map then shows where the earth is cut open, but the countries are
smaller:

``` r

tm_shape(World) +
    tm_polygons(fill = "life_exp", lwd = 0.5, fill.scale = tm_scale_intervals(values = "cols4all.pu_gn_div"),
                fill.legend = tm_legend("Life expectancy", position = tm_pos_in("left", "bottom"))) +
    tm_crs(mh_net_world()) +
    tm_layout(earth_boundary = TRUE, earth_boundary.color = "grey60", bg.color = "#DCEAF5",
              space.color = "white", frame = FALSE, outer.margins = 0, inner.margins = 0)
```

![](world_maps_files/figure-html/ocean-1.png)

For maps about the oceans, see the article [Ocean
maps](https://10mapz.com/myriahedral/articles/ocean_maps.md).

## Animation

With `tm_crs(net, animate = TRUE)`, the globe is unfolded into the net:

This is the net of map 1, now with the ocean and Antarctica: without
them, the globe would be hard to recognize. During the unfolding, the
countries are cut into pieces. To keep the animation calm, the ocean and
the countries are drawn with borders in their own fill color, and the
country borders are drawn as lines on top:

``` r

data(World)
earth = sf::st_make_grid(sf::st_as_sfc(sf::st_bbox(c(xmin = -180, ymin = -90, xmax = 180, ymax = 90), crs = 4326)),
                         cellsize = 30)
borders = sf::st_cast(sf::st_geometry(World), "MULTILINESTRING")
pal = tm_scale_intervals(values = "cols4all.pu_gn_div")
anim = tm_shape(earth) +
    tm_polygons(fill = "#DCEAF5", col = "#DCEAF5") +
tm_shape(World) +
    tm_polygons(fill = "life_exp", col = "life_exp", fill.scale = pal, col.scale = pal,
                fill.legend = tm_legend("Life expectancy", position = tm_pos_in("left", "bottom")),
                col.legend = tm_legend_combine("fill")) +
tm_shape(borders) +
    tm_lines(col = "grey30", lwd = 0.5) +
    tm_crs(net, animate = TRUE) +
    tm_layout(earth_boundary = FALSE, bg.color = "white", frame = FALSE, outer.margins = 0, inner.margins = 0) +
    tm_animate_fast(nframes = 60, fps = 24, play = "pingpong")
tmap_animation(anim, filename = "life_exp.mp4", width = 1600, height = 1030, dpi = 150)
```

Saving a video requires the **av** package. The net has many faces, so
this takes a long time. For a quick result, use
`mh_net(center = c(10, 50), angle = 20)`, which has four times fewer
faces. In that net, however, Spain is glued to Morocco. The video above
was made with the script `data-raw/life_exp_video.R` in the package
repository, which creates the frames in parallel.

## ggplot2

In **ggplot2** (and other packages), unfold the data first with
[`mh_unfold()`](https://10mapz.com/myriahedral/reference/mh_unfold.md).
Since **ggplot2** cannot (yet) plot data in a local coordinate reference
system, remove it with `sf::st_set_crs(x, NA)`:

``` r

library(ggplot2)
world = sf::st_set_crs(mh_unfold(World, net), NA)
ggplot(world) +
    geom_sf(aes(fill = life_exp), colour = "grey40", linewidth = 0.1) +
    scale_fill_distiller("Life expectancy", palette = "PRGn", direction = 1) +
    theme_void(base_size = 14) +
    theme(legend.position = "inside", legend.position.inside = c(0.08, 0.2))
```

![](world_maps_files/figure-html/ggplot2-1.png)

For a map with the ocean, draw `mh_outline(net)` first, in the same way.
See the section “Unfolding spatial data” of the article [Myriahedral
projections](https://10mapz.com/myriahedral/articles/myriahedral.html#unfolding-spatial-data).

## More choice

- Another corner for the legend, another layout, or your own angle: see
  [`?mh_net_world`](https://10mapz.com/myriahedral/reference/mh_net_world.md).
- How accurate the maps are, and how to make a net from scratch: see the
  article [Design your own
  net](https://10mapz.com/myriahedral/articles/custom_nets.md).
