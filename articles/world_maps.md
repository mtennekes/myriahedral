# Thematic world maps

``` r

library(myriahedral)
library(tmap)
data(World, metro)
```

This vignette is about myriahedral projections for thematic world maps,
such as a choropleth of life expectancy, or a map of the largest cities.
Which projection works well, how can its orientation be changed, and how
can we make sure that the countries are not cut?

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
    tm_polygons(fill = "grey90") +
    tm_crs(mh_net()) +
    tm_layout(earth_boundary = TRUE, earth_boundary.color = "#4A84B8", bg.color = "#4A84B8", frame = FALSE)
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

(These nets use `heal = 0.5`, see below.) The default net is rather
tall. With the center in Europe and a small rotation, it fits a
landscape page much better. With the center in the Pacific, the Americas
are on the other side:

``` r

nets = list(
    "center = c(20, 20)" = mh_net(heal = 0.5),
    "center = c(10, 50), angle = 18" = mh_net(center = c(10, 50), angle = 18, heal = 0.5),
    "center = c(140, 20), angle = -62" = mh_net(center = c(140, 20), angle = -62, heal = 0.5))
oldpar = par(mfrow = c(1, 3), mar = c(0, 0, 2, 0))
for (nm in names(nets)) plot(nets[[nm]], main = nm)
```

![](world_maps_files/figure-html/orientation-1.png)

``` r

par(oldpar)
```

## Which countries are cut?

[`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md)
measures how far the *open* cuts run through each country. Cuts that are
healed (see below) are closed in the map, so they do not count. A
country is *split* when an open cut runs through it for more than 10 km.

``` r

net = mh_net(center = c(10, 50), angle = 18)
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
    tm_polygons(fill = "split", fill.scale = tm_scale_categorical(values = c("grey90", "#C0392B")),
                fill.legend = tm_legend("")) +
    tm_crs(net) +
    tm_layout(earth_boundary = TRUE, earth_boundary.color = "#4A84B8", bg.color = "#4A84B8", frame = FALSE)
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

Rotating the mesh moves the cuts. We tried 30 random rotations: the
number of split countries ranged from 15 to 29. Finer meshes (level 5)
and other polyhedra gave similar or higher numbers. So the rotation
matters, but no rotation keeps all countries intact, because the
enclosed seas always have to be reached.

## Healing

A slit is healed when its gap is smaller than `heal` times the edge
length (by default `0.1`). The gap is filled, so that the land on both
sides is connected again. A larger value closes more slits, at the
expense of a little more distortion near the slits. In a world map, this
is hardly visible:

``` r

oldpar = par(mfrow = c(1, 3), mar = c(0, 0, 2, 0))
for (h in c(0.1, 0.3, 0.5)) {
    net_h = mh_net(center = c(10, 50), angle = 18, heal = h)
    asia = mh_unfold(World[World$continent == "Asia", ], net_h)
    b = sf::st_bbox(asia)
    plot(mh_outline(net_h), col = "#4A84B8", border = NA, xlim = b[c(1, 3)], ylim = b[c(2, 4)],
         main = paste0("heal = ", h, " (", sum(mh_cuts(World, net_h)$split), " countries split)"))
    plot(sf::st_geometry(mh_unfold(World, net_h)), col = "#F5EAC8", border = "grey50", lwd = 0.5, add = TRUE)
}
```

![](world_maps_files/figure-html/heal-1.png)

``` r

par(oldpar)
```

For thematic world maps, we recommend `heal = 0.5`. With it, only a few
countries are split, mainly at the straits around the Mediterranean and
the Black Sea:

``` r

net_a = mh_net(center = c(10, 50), angle = 18, heal = 0.5)
split_a = mh_cuts(World, net_a)$split
World$name[split_a]
#> [1] "Bulgaria" "Italy"    "Morocco"  "Russia"   "Somalia"  "Spain"    "Turkey"
```

## Every country intact (at least once)

The cuts have to cross land somewhere, but *where* can be chosen. With
`mh_weights(protect = )`, the edges inside the given polygons get an
extra weight, so the cuts are routed around them where possible. When
the countries that are split in `net_a` are protected, the cuts are
routed elsewhere:

``` r

net_b = mh_net(weights = mh_weights(protect = World[split_a, ]), center = c(10, 50), angle = 16, heal = 0.5)
split_b = mh_cuts(World, net_b)$split
World$name[split_b]
#>  [1] "Djibouti"             "Egypt"                "Eritrea"             
#>  [4] "Ethiopia"             "Greece"               "Iran"                
#>  [7] "Israel"               "Jordan"               "Pakistan"            
#> [10] "Qatar"                "Saudi Arabia"         "United Arab Emirates"
#> [13] "Yemen"
```

Now the cuts cross the Suez isthmus and the Arabian peninsula, instead
of the Strait of Gibraltar and the Bosporus. Since no country is split
in both nets, every country is intact in at least one of them:

``` r

any(split_a & split_b)
#> [1] FALSE
```

``` r

World$net_a = ifelse(split_a, "split", "intact")
World$net_b = ifelse(split_b, "split", "intact")
map_split = function(var, net, title) {
    tm_shape(World) +
        tm_polygons(fill = var, fill.scale = tm_scale_categorical(values = c("grey90", "#C0392B")),
                    fill.legend = tm_legend_hide()) +
        tm_crs(net) +
        tm_title(title) +
        tm_layout(earth_boundary = TRUE, earth_boundary.color = "#4A84B8", bg.color = "#4A84B8", frame = FALSE)
}
tmap_arrange(map_split("net_a", net_a, "Split in net A"), map_split("net_b", net_b, "Split in net B"), ncol = 2)
```

![](world_maps_files/figure-html/ab_map-1.png)

The same approach works for a single country: protect it to make sure
that it is not split, and check the result with
[`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md).

## Thematic maps

A choropleth of life expectancy, in net A:

``` r

tm_shape(World) +
    tm_polygons(fill = "life_exp", fill.scale = tm_scale_intervals(values = "brewer.rd_yl_gn"),
                fill.legend = tm_legend("Life expectancy")) +
    tm_crs(net_a) +
    tm_layout(earth_boundary = TRUE, earth_boundary.color = "#DCEAF5", bg.color = "#DCEAF5", frame = FALSE)
```

![](world_maps_files/figure-html/life_exp-1.png)

The largest cities of the world, in net B:

``` r

tm_shape(World) +
    tm_polygons(fill = "grey92", col = "grey70") +
tm_shape(metro) +
    tm_bubbles(size = "pop2020", fill = "#C0392B", col = "white",
               size.legend = tm_legend("Population (2020)")) +
    tm_crs(net_b) +
    tm_layout(earth_boundary = TRUE, earth_boundary.color = "#DCEAF5", bg.color = "#DCEAF5", frame = FALSE)
```

![](world_maps_files/figure-html/metro-1.png)

## Summary

- For thematic world maps, use the default mesh and weights, with
  `heal = 0.5`.
- Use `center` to choose the region that is shown north up, and `angle`
  to fit the map on the page.
- Check which countries are split with
  [`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md).
  Some countries around enclosed seas are always split, but which ones
  can be chosen with `mh_weights(protect = )`. Two nets, such as net A
  and net B above, are enough to show every country intact at least
  once.
