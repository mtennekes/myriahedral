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

However, the filling adds area that does not exist on the globe. Without
healing, the projection is nearly equal-area: every country keeps its
area within 0.2%. With healing, a country that is crossed by a healed
slit becomes larger. For large countries this is negligible, but a small
country can be inflated considerably.
[`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md) also
returns the `area_ratio`: the area in the map divided by the area on the
globe.

``` r

heal_stats = do.call(rbind, lapply(c(0, 0.1, 0.3, 0.5), function(h) {
    x = mh_cuts(World, mh_net(heal = h))
    data.frame(heal = h, split = sum(x$split), inflated = sum(x$area_ratio > 1.1),
               most_inflated = World$name[which.max(x$area_ratio)], area_ratio = round(max(x$area_ratio), 2))
}))
heal_stats
#>   heal split inflated most_inflated area_ratio
#> 1  0.0   134        0      eSwatini       1.00
#> 2  0.1    23        1    Eq. Guinea       1.30
#> 3  0.3    14        2    Eq. Guinea       1.30
#> 4  0.5     7        3      Djibouti       1.87
```

Here, *inflated* means more than 10% larger. With `heal = 0.5`, Djibouti
is almost twice as large as it should be, because a wide slit through
the Bab-el-Mandeb is healed. So healing is a trade-off between splits
and area:

- For maps of points or lines, such as a bubble map, area is not
  important, and `heal = 0.5` is a good choice.
- For choropleths, area does matter: a country that is larger than it
  should be draws more attention to its color. A lower value of `heal`
  avoids most of the inflation, but splits more countries.
  Alternatively, use `heal = 0.5` and protect the inflated countries, so
  that the slits are routed around them (see below).

## Every country intact (at least once)

The cuts have to cross land somewhere, but *where* can be chosen. With
`mh_weights(protect = )`, the edges inside the given polygons get an
extra weight, so the cuts and slits are routed around them where
possible.

We call a country *broken* when it is split, or inflated by more than
10%. For the first net, net A, we protect the countries that are
inflated with `heal = 0.5`:

``` r

broken = function(net) {
    x = mh_cuts(World, net)
    x$split | x$area_ratio > 1.1
}
x0 = mh_cuts(World, mh_net(heal = 0.5))
net_a = mh_net(weights = mh_weights(protect = World[x0$area_ratio > 1.1, ]),
               center = c(10, 50), angle = 18, heal = 0.5)
broken_a = broken(net_a)
World$name[broken_a]
#> [1] "Bulgaria" "Greece"   "Italy"    "Morocco"  "Russia"   "Spain"    "Turkey"
```

In net A, only a few countries are split, mainly at the straits around
the Mediterranean and the Black Sea, and no country is inflated by more
than 10%. For the second net, net B, we protect the countries that are
broken in net A:

``` r

net_b = mh_net(weights = mh_weights(protect = World[broken_a, ]),
               center = c(10, 50), angle = 16, heal = 0.5)
broken_b = broken(net_b)
World$name[broken_b]
#>  [1] "Bangladesh"           "Djibouti"             "Egypt"               
#>  [4] "Eq. Guinea"           "Eritrea"              "Ethiopia"            
#>  [7] "Iran"                 "Israel"               "Jordan"              
#> [10] "Libya"                "Montenegro"           "Pakistan"            
#> [13] "Qatar"                "Romania"              "Saudi Arabia"        
#> [16] "Serbia"               "Somalia"              "United Arab Emirates"
#> [19] "Yemen"
```

Now the cuts cross the Suez isthmus and the Arabian peninsula, instead
of the Strait of Gibraltar and the Bosporus. The open cuts are the dark
lines, and the broken countries are red:

``` r

region = World[World$name %in% c("Spain", "Morocco", "Iran", "Somalia"), ]
oldpar = par(mfrow = c(1, 2), mar = c(0, 0, 2, 0))
for (k in 1:2) {
    net = list(net_a, net_b)[[k]]
    b = sf::st_bbox(mh_unfold(region, net))
    plot(mh_outline(net), col = "#4A84B8", border = NA, xlim = b[c(1, 3)], ylim = b[c(2, 4)],
         main = c("Net A", "Net B")[k])
    plot(sf::st_geometry(mh_unfold(World, net)), border = "grey50", lwd = 0.5, add = TRUE,
         col = ifelse(list(broken_a, broken_b)[[k]], "#E8A39B", "#F5EAC8"))
    plot(sf::st_boundary(mh_outline(net)), col = "#7B1E14", lwd = 1.2, add = TRUE)
}
```

![](world_maps_files/figure-html/ab_map-1.png)

``` r

par(oldpar)
```

No country is broken in both nets, so every country is intact, and has
(almost) its true area, in at least one of them:

``` r

any(broken_a & broken_b)
#> [1] FALSE
```

The same approach works for a single country: protect it to make sure
that it is not split, and check the result with
[`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md).

## Thematic maps

A choropleth of life expectancy, in net A, in which no country is
inflated by more than 10%:

``` r

tm_shape(World) +
    tm_polygons(fill = "life_exp", fill.scale = tm_scale_intervals(values = "brewer.rd_yl_gn"),
                fill.legend = tm_legend("Life expectancy")) +
    tm_crs(net_a) +
    tm_layout(earth_boundary = TRUE, earth_boundary.color = "#DCEAF5", bg.color = "#DCEAF5", frame = FALSE)
```

![](world_maps_files/figure-html/life_exp-1.png)

The largest cities of the world, in net B. In a bubble map, the
inflation of a few countries in net B does not matter:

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
  `heal = 0.5`. For choropleths, check the `area_ratio` from
  [`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md),
  and protect the countries that are inflated.
- Use `center` to choose the region that is shown north up, and `angle`
  to fit the map on the page.
- Check which countries are split with
  [`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md).
  Some countries around enclosed seas are always split, but which ones
  can be chosen with `mh_weights(protect = )`. Two nets, such as net A
  and net B above, are enough to show every country intact at least
  once.
