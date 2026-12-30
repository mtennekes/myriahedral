# Thematic world maps

``` r

library(myriahedral)
library(tmap)
data(World, metro)
```

This article is about myriahedral projections for thematic world maps,
such as a choropleth of life expectancy, or a map of the largest cities.
Which projection works well, how can its orientation be changed, and how
can we make sure that the countries are not cut?

All maps are made with **tmap** (version 4.5 or later), in which a net
can be used as map projection directly. Most maps use these colors for
the ocean and the land:

``` r

col_ocean = "#4A84B8"
col_land = "#F5EAC8"
```

## Which projection?

For a map of the countries, the land should be intact, so the cuts
should run through the oceans. This is what `mh_weights("land")` (the
default) does.

The mesh is less important. The default, an icosahedron subdivided four
times (5120 faces), is a good choice: the distortion within the faces is
already small, and the map has a manageable number of interruptions. A
finer mesh (level 5) has even less distortion, but more vertices, and
since every vertex needs a cut, more slits through the land. Other
polyhedra (an octahedron at level 5, a dodecahedron at level 3) give
similar results.

``` r

tm_shape(World) +
    tm_polygons(fill = col_land) +
    tm_crs(mh_net()) +
    tm_layout(earth_boundary = TRUE, earth_boundary.color = col_ocean, bg.color = col_ocean, frame = FALSE)
```

![](world_maps_files/figure-html/default-1.png)

## Orientation

There are three ways to change the orientation of the map:

- `center` (in
  [`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md)): the
  face that contains this point is placed upright (north up), and the
  rest of the net is attached to it. This does not change the cuts: the
  net only turns. By default, `center = c(20, 20)`, in Africa.
- `angle` (in
  [`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md)):
  rotates the whole net, e.g. to fit it on a landscape page. North is
  then no longer exactly up at the center.
- `rotation` (in
  [`mh_mesh()`](https://10mapz.com/myriahedral/reference/mh_mesh.md)):
  rotates the polyhedron before the earth is projected on it. This
  changes all faces, and therefore the cuts.

The default net is rather tall. With the center in Europe and a small
rotation, it fits a landscape page much better. With the center in the
Pacific, the Americas are on the other side:

``` r

map_net = function(net, title) {
    tm_shape(World) +
        tm_polygons(fill = col_land, col = NULL) +
        tm_crs(net) +
        tm_title(title, size = 0.8) +
        tm_layout(earth_boundary = TRUE, earth_boundary.color = col_ocean, bg.color = col_ocean, frame = FALSE)
}
tmap_arrange(
    map_net(mh_net(), "center = c(20, 20)"),
    map_net(mh_net(center = c(10, 50), angle = 20), "center = c(10, 50), angle = 20"),
    map_net(mh_net(center = c(140, 20), angle = -62), "center = c(140, 20), angle = -62"),
    ncol = 3)
```

![](world_maps_files/figure-html/orientation-1.png)

## Which countries are cut?

[`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md)
measures how far the *open* cuts run through each country. Cuts that are
healed (see below) are closed in the map, so they do not count. A
country is *split* when an open cut runs through it for more than 10 km.
To show where the cuts are, we first use a net with little healing
(`heal = 0.1`, filled):

``` r

net = mh_net(center = c(10, 50), angle = 20, heal = 0.1, heal_method = "fill")
World$split = factor(mh_cuts(World, net)$split, levels = c(FALSE, TRUE), labels = c("intact", "split"))
World$name[World$split == "split"]
#>  [1] "Azerbaijan" "Bangladesh" "Brazil"     "Bulgaria"   "Canada"    
#>  [6] "Chile"      "China"      "Djibouti"   "Eritrea"    "Ethiopia"  
#> [11] "Germany"    "India"      "Italy"      "Kazakhstan" "Morocco"   
#> [16] "Pakistan"   "Russia"     "Somalia"    "Spain"      "Tanzania"  
#> [21] "Turkey"     "Vietnam"    "Yemen"
```

``` r

tm_shape(World) +
    tm_polygons(fill = "split", fill.scale = tm_scale_categorical(values = c(col_land, "#C0392B")),
                fill.legend = tm_legend("", position = tm_pos_in("left", "bottom"))) +
    tm_crs(net) +
    tm_layout(earth_boundary = TRUE, earth_boundary.color = col_ocean, bg.color = col_ocean, frame = FALSE)
```

![](world_maps_files/figure-html/cuts_map-1.png)

There are two reasons why countries are cut, even though the cuts are
placed in the oceans as much as possible.

1.  **Enclosed seas.** The cuts form a tree that reaches every vertex of
    the mesh, also the vertices in the Mediterranean, the Black Sea, the
    Red Sea, the Persian Gulf, the Baltic Sea and the Caspian Sea. To
    get there, a cut has to cross land, usually at a strait, such as the
    Strait of Gibraltar (Spain and Morocco), the Bosporus (Turkey and
    Bulgaria) or the Bab-el-Mandeb (Yemen, Djibouti and Eritrea).
2.  **Large land masses.** Every vertex needs a cut, also the vertices
    inside the continents. These *slits* run from the coast into the
    land. Most of them are almost closed: they are *healed* when the
    data are unfolded. But slits that serve many vertices, deep inside
    large countries such as Russia, China, Canada and Kazakhstan, are
    wider, and remain open.

Rotating the mesh moves the cuts. With this net, we tried 30 random
rotations: the number of split countries ranged from 15 to 29. Finer
meshes (level 5) and other polyhedra gave similar or higher numbers. So
the rotation matters, but no rotation keeps all countries intact,
because the enclosed seas always have to be reached.

## Healing

A slit is healed when its gap is smaller than `heal` times the edge
length (by default `0.3`). There are two methods to heal a slit
(`heal_method`): filling and relaxing (the default).

### Filling

With `heal_method = "fill"`, the gap is filled, so that the land on both
sides is connected again. But the filling adds area that does not exist
on the globe. Without healing, the projection is nearly equal-area:
every country keeps its area within 0.2%. With healing, a country that
is crossed by a healed slit becomes larger. For large countries this is
negligible, but a small country can be inflated considerably.
[`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md) also
returns the `area_ratio`: the area in the map divided by the area on the
globe.

``` r

heal_stats = function(heal, heal_method) {
    do.call(rbind, lapply(heal, function(h) {
        x = mh_cuts(World, mh_net(heal = h, heal_method = heal_method))
        data.frame(heal = h, split = sum(x$split), off_5pct = sum(abs(x$area_ratio - 1) > 0.05),
                   min_ratio = round(min(x$area_ratio), 2), max_ratio = round(max(x$area_ratio), 2))
    }))
}
heal_stats(c(0, 0.1, 0.3, 0.5), "fill")
#>   heal split off_5pct min_ratio max_ratio
#> 1  0.0   134        0         1      1.00
#> 2  0.1    23        2         1      1.30
#> 3  0.3    14        3         1      1.30
#> 4  0.5     7        5         1      1.87
```

Here, `off_5pct` is the number of countries of which the area is more
than 5% off. With `heal = 0.5`, only 7 countries are split, but Djibouti
is almost twice as large as it should be, because a wide slit through
the Bab-el-Mandeb is filled.

### Relaxing

With `heal_method = "relax"` (the default), the two sides of a healed
slit are glued instead, and the net is *relaxed*: the faces are deformed
slightly, as little as possible, until the net is flat again. The angle
that is missing at the vertices is not filled in one place, but spread
over the surrounding faces.

Since this costs only a little distortion, much more can be glued: all
cuts through the land are glued, whatever their width, so also the cuts
across the straits toward the enclosed seas. On a sphere, the angle that
is missing in a region is proportional to its area. For the
Mediterranean, this is only about 3.5 degrees in total, which is easily
spread over the surrounding land. The cuts that remain open run through
the oceans only.

``` r

heal_stats(c(0.1, 0.3), "relax")
#>   heal split off_5pct min_ratio max_ratio
#> 1  0.1     1       12      0.95      1.08
#> 2  0.3     0       19      0.94      1.08
```

With `heal = 0.3`, no country is split, and the area of every country is
within 10% of its true area, most of them within 5%. This is the
default.

The difference, zoomed in on the region from the Mediterranean to the
Arabian Sea. The dark lines are the edges of the net: the cuts that are
open.

``` r

region = sf::st_as_sfc(sf::st_bbox(c(xmin = -15, ymin = 5, xmax = 65, ymax = 48), crs = 4326))
map_region = function(net, title) {
    tm_shape(mh_outline(net), bbox = sf::st_bbox(mh_unfold(region, net))) +
        tm_polygons(fill = col_ocean, col = "#7B1E14", lwd = 1.2) +
    tm_shape(World) +
        tm_polygons(fill = col_land, col = "grey50", lwd = 0.5) +
        tm_crs(net) +
        tm_title(title, size = 0.9) +
        tm_layout(frame = FALSE)
}
tmap_arrange(
    map_region(mh_net(center = c(10, 50), angle = 20, heal = 0.5, heal_method = "fill"), "heal = 0.5, filled"),
    map_region(mh_net(center = c(10, 50), angle = 20), "heal = 0.3, relaxed (default)"),
    ncol = 2)
```

![](world_maps_files/figure-html/compare-1.png)

The relaxed net is no longer exactly gnomonic within each face, but the
distortion stays small, and it is spread evenly, so there are no visible
kinks.

## Thematic maps

For the thematic maps, we use
[`mh_net_world()`](https://10mapz.com/myriahedral/reference/mh_net_world.md):
a net that is optimized for maps of countries. The mesh is finer, and
Europe and Africa are cut apart in the Mediterranean Sea, so that the
areas of the countries are more accurate. The net is rotated such that
there is space for the legend in a corner. See the article “Nets for
choropleths” for the options.

The maps above show the ocean, to see where it is cut. In a thematic map
of countries or cities, the ocean only takes space. Therefore, we leave
it out, together with Antarctica and the French Southern Territories
(remote islands without a permanent population). With
`land_only = TRUE`, the net is rotated such that the land is as large as
possible. The maps are as wide as the page; their height follows from
the shape of the land:

``` r

net = mh_net_world(land_only = TRUE)
World_land = World[!World$iso_a3 %in% c("ATA", "ATF"), ]
b = sf::st_bbox(mh_unfold(World_land, net))
asp = unname((b["ymax"] - b["ymin"]) / (b["xmax"] - b["xmin"]))
asp
#> [1] 0.6500612
```

This ratio is used for the size of the figures
(`fig.width = 9, fig.height = 9 * asp`). The margins are almost removed,
and the legend is placed in the empty space at the bottom left.

A choropleth of life expectancy:

``` r

tm_shape(World_land) +
    tm_polygons(fill = "life_exp", fill.scale = tm_scale_intervals(values = "cols4all.pu_gn_div"),
                fill.legend = tm_legend("Life expectancy", position = tm_pos_in("left", "bottom"))) +
    tm_crs(net) +
    tm_layout(frame = FALSE, outer.margins = 0, inner.margins = 0.01)
```

![](world_maps_files/figure-html/life_exp-1.png)

A similar map, animated: with `tm_crs(net, animate = TRUE)`, the globe
is unfolded into the net. Since the net of
[`mh_net_world()`](https://10mapz.com/myriahedral/reference/mh_net_world.md)
has many faces, animating it takes long. Therefore, we use
[`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md) here.
The relaxed net is unfolded as well: the faces are deformed gradually,
so that the glued cuts close at the end. This map does include the
ocean: without it, the globe would be hard to recognize.

During the unfolding, the cuts are open, and the faces and countries are
cut into pieces. To keep the animation calm, the seams between these
pieces are hidden: the ocean is drawn as a layer of polygons covering
the whole earth (instead of the boundary of the net,
`earth_boundary = FALSE`), and both the ocean and the countries are
drawn with borders in their own fill color. The country borders are
drawn as lines on top, so that they are not drawn along the cuts:

``` r

net_anim = mh_net(center = c(10, 50), angle = 20)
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
    tm_crs(net_anim, animate = TRUE) +
    tm_layout(earth_boundary = FALSE, bg.color = "white", frame = FALSE, outer.margins = 0, inner.margins = 0) +
    tm_animate_fast(nframes = 60, fps = 24, play = "pingpong")
```

Printing `anim` shows the animation as a GIF. For a sharper and smaller
file, save it as a video (this requires the **av** package):

``` r

tmap_animation(anim, filename = "life_exp.mp4", width = 1600, height = round(1600 * asp), dpi = 150)
```

    #> Creating frames
    #> 
    #> Creating animation
    #> Animation saved to /tmp/RtmpYTn5o4/file227f58574bf2.mp4

The largest cities of the world:

``` r

tm_shape(World_land) +
    tm_polygons(fill = "grey92", col = "grey70") +
tm_shape(metro) +
    tm_bubbles(size = "pop2020", fill = "#C0392B", col = "white",
               size.legend = tm_legend("Population (2020)", position = tm_pos_in("left", "bottom"))) +
    tm_crs(net) +
    tm_layout(frame = FALSE, outer.margins = 0, inner.margins = 0.01)
```

![](world_maps_files/figure-html/metro-1.png)

## Protecting areas

With `mh_weights(protect = )`, the edges inside the given polygons get
an extra weight, so the cuts are routed around them where possible. The
cuts through protected areas are glued as well (unless
`heal_method = "fill"`). This is useful when the land is not kept
intact, as in ocean maps (see the article “Ocean maps”): protect a
country, and it is not cut. Check the result with
[`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md).

## Summary

- The defaults of
  [`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md) work
  well: no country is split, and areas are within 10%.
- Use `center` to choose the region that is shown north up, and `angle`
  to fit the map on the page.
- Leave out the ocean in thematic maps, unless it matters: the land is
  then much larger.
- Use the shape of the net (or of the land) to set the size of the
  figure, and place the legend in an empty corner.
- Check which countries are split, and how much their area is off, with
  [`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md).
- For choropleths, use `mh_net_world(land_only = TRUE)`. See the article
  “Nets for choropleths”.
