# Nets for choropleths

``` r

library(myriahedral)
library(tmap)
data(World)
# without Antarctica and the French Southern Territories
World = World[!World$iso_a3 %in% c("ATA", "ATF"), ]
```

Which net should you use for a world choropleth?
[`mh_net_world()`](https://10mapz.com/myriahedral/reference/mh_net_world.md)
creates nets that are optimized for this purpose: no country is split,
the areas are almost right, and there is an empty corner for the legend.
This article shows the options, and how much the countries are
distorted. See the article “Thematic world maps” for the basics
(orientation, cuts and healing).

First, a map with the ocean:

``` r

tm_shape(World) +
    tm_polygons(fill = "life_exp", lwd = 0.5, fill.scale = tm_scale_intervals(values = "cols4all.pu_gn_div"),
                fill.legend = tm_legend("Life expectancy", position = tm_pos_in("left", "bottom"))) +
    tm_crs(mh_net_world()) +
    tm_layout(earth_boundary = TRUE, earth_boundary.color = "grey60", bg.color = "#DCEAF5",
              space.color = "white", frame = FALSE, outer.margins = 0, inner.margins = 0)
```

![](choropleth_nets_files/figure-html/default-1.png)

This map shows how the earth is cut open. But the ocean takes a lot of
space, while a choropleth is about the countries. Without the ocean, the
land can be much larger. With `land_only = TRUE`, the net is rotated
such that the land fits the page, instead of the whole net:

``` r

net_land = mh_net_world(land_only = TRUE)
tm_shape(World) +
    tm_polygons(fill = "life_exp", lwd = 0.5, fill.scale = tm_scale_intervals(values = "cols4all.pu_gn_div"),
                fill.legend = tm_legend("Life expectancy", position = tm_pos_in("left", "bottom"))) +
    tm_crs(net_land) +
    tm_layout(frame = FALSE, outer.margins = 0, inner.margins = 0.01)
```

![](choropleth_nets_files/figure-html/land_only-1.png)

At the same width of the map, the area of the countries is about 2.0
times as large. The cuts and the shapes of the countries are the same.
Antarctica is left out, and so are the French Southern Territories:
these remote islands have no permanent population, but would take a lot
of space.

In the rest of this article, the choropleths show the land only. The
maps of the distortion show the ocean as well.

There are two choices:

1.  Where should the legend be? The net can be rotated freely, so choose
    the corner (`legend`) and the orientation of the page (`page`).
2.  Which part of the world should be in the middle? This is determined
    by how the continents are connected (`layout`).

## The corner for the legend

In a myriahedral map, north can be in any direction, so the rotation can
be used to make space for the legend.
[`mh_net_world()`](https://10mapz.com/myriahedral/reference/mh_net_world.md)
tries all angles (in whole degrees). It selects the one for which the
map (with `land_only = TRUE`: the land) is as large as possible on the
page, given that a legend fits in the corner. These are the results for
the default layout:

``` r

corners = c("topleft", "topright", "bottomleft", "bottomright")
map_corner = function(corner, page) {
    net = mh_net_world(legend = corner, page = page, land_only = TRUE)
    pos = tm_pos_in(if (grepl("left", corner)) "left" else "right", if (grepl("top", corner)) "top" else "bottom")
    tm_shape(World) +
        tm_polygons(fill = "life_exp", lwd = 0.3, fill.scale = tm_scale_intervals(values = "cols4all.pu_gn_div"),
                    fill.legend = tm_legend("Life expectancy", position = pos)) +
        tm_crs(net) +
        tm_title(paste0(corner, " (angle = ", net$angle, ")"), size = 1.3, position = tm_pos_out("center", "top")) +
        tm_layout(frame = FALSE, inner.margins = 0.01, scale = 0.6)
}
```

With `page = "landscape"` (the default):

![](choropleth_nets_files/figure-html/corners_landscape-1.png)

With `page = "portrait"`:

![](choropleth_nets_files/figure-html/corners_portrait-1.png)

Every corner is possible, for both page orientations. To choose the
rotation yourself, use `angle`. See the article “Which way is up?” for
more about orientation.

## The layout

In the default layout, `"bering"`, America is attached to Russia at the
Bering Strait. Asia is then the hub of the map. In the other layouts,
the Bering Strait is cut, and America is attached elsewhere, to put
another part of the world in the middle:

``` r

layouts = c("bering", "africa", "americas", "pacific", "north_atlantic")
nets = lapply(layouts, mh_net_world, land_only = TRUE)
names(nets) = layouts
```

### How accurate are they?

``` r

area = as.numeric(sf::st_area(sf::st_transform(World, 4326)))
stats = lapply(nets, function(net) mh_cuts(World, net))
```

| Layout | Default legend corner | America is attached via | Split countries | Mean area error | More than 5% off | Most shrunk | Most inflated | Mean angle error | Height / width |
|:---|:---|:---|---:|:---|---:|:---|:---|:---|:---|
| bering | bottomleft | Alaska – Russia | 0 | 0.7% | 0 | -3.2% (Kazakhstan) | +4.9% (Cyprus) | 0.7° | 0.65 |
| africa | bottomright | Brazil – West Africa | 0 | 0.7% | 0 | -3.2% (Kazakhstan) | +4.8% (Cyprus) | 0.7° | 0.51 |
| americas | topleft | Brazil – West Africa, Peru – Australia | 0 | 0.7% | 0 | -3.2% (Kazakhstan) | +4.8% (Cyprus) | 0.7° | 0.42 |
| pacific | bottomleft | New Guinea – Ecuador | 0 | 0.7% | 0 | -3.2% (Kazakhstan) | +4.9% (Cyprus) | 0.7° | 0.53 |
| north_atlantic | topleft | Greenland – Europe | 0 | 0.7% | 1 | -3.2% (Kazakhstan) | +5.2% (Cyprus) | 0.7° | 0.72 |

- *Area error*: the difference between the area of a country in the map
  and its true area. The mean is weighted by the area of the countries.
- *Angle error*: the maximum angular deformation (Tissot), averaged over
  the land. It is 0 when shapes are preserved.
- *Height / width*: of the land. Use it to set the size of the figure.

The layouts are almost equally accurate. The distortion comes from
flattening the land, which is the same for each of them, and hardly from
the way in which the continents are connected. So the choice can be
based on the layout.

The layouts differ in which continents are upright. This is the
direction of north in the middle of each continent, in degrees clockwise
from straight up:

|                | Europe | Asia | Africa | North America | South America | Australia |
|:---------------|-------:|-----:|-------:|--------------:|--------------:|----------:|
| bering         |    -25 |  -85 |    -43 |           129 |           126 |       -90 |
| africa         |     12 |  -48 |     -6 |             4 |             0 |       -53 |
| americas       |     30 |  -29 |     12 |            22 |            18 |       -36 |
| pacific        |     65 |    5 |     47 |            17 |            13 |         4 |
| north_atlantic |    -35 |  -95 |    -54 |            78 |            74 |      -100 |

## Maps of the layouts

Each layout is shown with a choropleth of life expectancy (land only),
and with two maps of the distortion: the area error (green: too large,
purple: too small) and the angle error. The maps of the distortion show
the whole net, so also where the ocean is cut. Antarctica is left out,
but its place in the net is still visible.

``` r

layout_land = tm_layout(frame = FALSE, outer.margins = 0, inner.margins = 0.01)
layout_earth = tm_layout(earth_boundary = TRUE, earth_boundary.color = "grey60", bg.color = "#DCEAF5",
                         space.color = "white", frame = FALSE, outer.margins = 0, inner.margins = 0)
bottom = function(title) {
    tm_legend(title, position = tm_pos_out("center", "bottom"), orientation = "landscape", frame = FALSE)
}
map_life_exp = function(name) {
    tm_shape(World) +
        tm_polygons(fill = "life_exp", lwd = 0.5, fill.scale = tm_scale_intervals(values = "cols4all.pu_gn_div"),
                    fill.legend = bottom("Life expectancy")) +
        tm_crs(nets[[name]]) +
        layout_land
}
map_distortion = function(name) {
    x = World
    x$area_error = 100 * (stats[[name]]$area_ratio - 1)
    x$angle_error = stats[[name]]$angle_dist
    area_map = tm_shape(x) +
        tm_polygons(fill = "area_error", lwd = 0.3, fill.legend = bottom("Area error (%)"),
                    fill.scale = tm_scale_intervals(breaks = c(-15, -5, -3, -1, 1, 3, 5, 15), midpoint = 0,
                                                    labels = c("-15 to -5", "-5 to -3", "-3 to -1", "-1 to 1", "1 to 3", "3 to 5", "5 to 15"),
                                                    values = "cols4all.pu_gn_div")) +
        tm_crs(nets[[name]]) + layout_earth
    angle_map = tm_shape(x) +
        tm_polygons(fill = "angle_error", lwd = 0.3, fill.legend = bottom("Angle error (degrees)"),
                    fill.scale = tm_scale_intervals(breaks = c(0, 1, 2, 3, 4, 10),
                                                    labels = c("0 to 1", "1 to 2", "2 to 3", "3 to 4", "4 to 10"), values = "brewer.yl_or_br")) +
        tm_crs(nets[[name]]) + layout_earth
    tmap_arrange(area_map, angle_map, ncol = 2)
}
```

### Layout “bering”

The default. The Americas, Asia, Europe and Africa are connected via
land, without a detour through the ocean.

![](choropleth_nets_files/figure-html/map_bering-1.png)

    #> [plot mode] fit legend/component: Some legend items or map components do not
    #> fit well, and are therefore rescaled.
    #> ℹ Set the tmap option `component.autoscale = FALSE` to disable rescaling.

![](choropleth_nets_files/figure-html/dist_bering-1.png)

### Layout “africa”

South America is attached to West Africa. Africa and Europe are in the
middle, and the map resembles a conventional world map, with the
Americas on the left and Asia and Australia on the right.

![](choropleth_nets_files/figure-html/map_africa-1.png)

    #> [plot mode] fit legend/component: Some legend items or map components do not
    #> fit well, and are therefore rescaled.
    #> ℹ Set the tmap option `component.autoscale = FALSE` to disable rescaling.

![](choropleth_nets_files/figure-html/dist_africa-1.png)

### Layout “americas”

Like the previous one, but Australia is detached from Asia, and attached
to South America. The Americas are now between the other continents, and
upright.

![](choropleth_nets_files/figure-html/map_americas-1.png)

    #> [plot mode] fit legend/component: Some legend items or map components do not
    #> fit well, and are therefore rescaled.
    #> ℹ Set the tmap option `component.autoscale = FALSE` to disable rescaling.

![](choropleth_nets_files/figure-html/dist_americas-1.png)

### Layout “pacific”

Oceania is in the middle, with Asia, Europe and Africa on the left and
the Americas on the right. The price is a lot of empty space between the
continents.

![](choropleth_nets_files/figure-html/map_pacific-1.png)

    #> [plot mode] fit legend/component: Some legend items or map components do not
    #> fit well, and are therefore rescaled.
    #> ℹ Set the tmap option `component.autoscale = FALSE` to disable rescaling.

![](choropleth_nets_files/figure-html/dist_pacific-1.png)

### Layout “north_atlantic”

North America is attached to Europe, via Greenland and Iceland. Europe
and North America are side by side in the middle, but both are tilted.

![](choropleth_nets_files/figure-html/map_north_atlantic-1.png)

    #> [plot mode] fit legend/component: Some legend items or map components do not
    #> fit well, and are therefore rescaled.
    #> ℹ Set the tmap option `component.autoscale = FALSE` to disable rescaling.

![](choropleth_nets_files/figure-html/dist_north_atlantic-1.png)

## Distortion per country

The countries of which the area is most off, over all layouts:

|            | bering | africa | americas | pacific | north_atlantic |
|:-----------|-------:|-------:|---------:|--------:|---------------:|
| Cyprus     |  +4.9% |  +4.8% |    +4.8% |   +4.9% |          +5.2% |
| N. Cyprus  |  +4.0% |  +3.9% |    +3.9% |   +4.0% |          +4.3% |
| Bangladesh |  +3.3% |  +3.3% |    +3.2% |   +3.1% |          +3.3% |
| Kazakhstan |  -3.2% |  -3.2% |    -3.2% |   -3.2% |          -3.2% |
| Kyrgyzstan |  -3.1% |  -3.1% |    -3.1% |   -3.1% |          -3.1% |
| Lebanon    |  +2.5% |  +2.4% |    +2.4% |   +2.4% |          +2.6% |
| Uzbekistan |  -2.6% |  -2.6% |    -2.6% |   -2.6% |          -2.6% |
| Greece     |  +2.2% |  +2.1% |    +2.1% |   +2.1% |          +2.5% |
| Tajikistan |  -2.4% |  -2.4% |    -2.4% |   -2.4% |          -2.3% |
| Eq. Guinea |  +2.2% |  +2.3% |    +2.3% |   +2.2% |          +2.2% |
| Israel     |  +2.2% |  +2.1% |    +2.1% |   +2.1% |          +2.3% |
| Palestine  |  +2.1% |  +2.0% |    +2.0% |   +2.1% |          +2.2% |

All countries:

Area error (%) of all countries

|                          | bering | africa | americas | pacific | north_atlantic |
|:-------------------------|-------:|-------:|---------:|--------:|---------------:|
| Afghanistan              |   -0.2 |   -0.2 |     -0.2 |    -0.2 |           -0.2 |
| Albania                  |   +1.2 |   +1.2 |     +1.1 |    +1.2 |           +1.4 |
| Algeria                  |   -0.2 |   -0.2 |     -0.2 |    -0.2 |           -0.2 |
| Angola                   |   +0.7 |   +0.7 |     +0.7 |    +0.7 |           +0.7 |
| Argentina                |   -0.8 |   -0.9 |     -0.6 |    -0.7 |           -0.8 |
| Armenia                  |   -1.2 |   -1.2 |     -1.2 |    -1.2 |           -1.1 |
| Australia                |   -0.6 |   -0.6 |     -0.6 |    -0.7 |           -0.6 |
| Austria                  |   -0.1 |   -0.2 |     -0.1 |    -0.2 |           -0.1 |
| Azerbaijan               |   -1.5 |   -1.5 |     -1.5 |    -1.5 |           -1.4 |
| Bahamas                  |   -0.3 |   -0.3 |     -0.3 |    -0.3 |           -0.2 |
| Bangladesh               |   +3.3 |   +3.3 |     +3.2 |    +3.1 |           +3.3 |
| Belarus                  |   -1.1 |   -1.1 |     -1.0 |    -1.1 |           -1.3 |
| Belgium                  |   -0.2 |   -0.0 |     +0.0 |    -0.0 |           +0.6 |
| Belize                   |   -0.2 |   -0.2 |     -0.5 |    -0.3 |           -0.3 |
| Benin                    |   +0.9 |   +1.2 |     +1.2 |    +0.9 |           +0.9 |
| Bhutan                   |   +0.5 |   +0.5 |     +0.5 |    +0.5 |           +0.5 |
| Bolivia                  |   -0.2 |   -0.2 |     -1.0 |    +0.2 |           -0.2 |
| Bosnia and Herz.         |   +0.4 |   +0.4 |     +0.4 |    +0.4 |           +0.5 |
| Botswana                 |   -1.3 |   -1.3 |     -1.3 |    -1.3 |           -1.3 |
| Brazil                   |   -0.6 |   -0.6 |     -0.6 |    -0.7 |           -0.6 |
| Brunei                   |   +0.2 |   +0.2 |     +0.5 |    +0.4 |           +0.2 |
| Bulgaria                 |   +1.5 |   +1.5 |     +1.4 |    +1.5 |           +1.7 |
| Burkina Faso             |   -0.7 |   -0.5 |     -0.5 |    -0.7 |           -0.7 |
| Burundi                  |   -1.2 |   -1.2 |     -1.2 |    -1.2 |           -1.3 |
| Cambodia                 |   +0.3 |   +0.3 |     +0.3 |    +0.3 |           +0.3 |
| Cameroon                 |   +0.5 |   +0.6 |     +0.6 |    +0.5 |           +0.5 |
| Canada                   |   -0.4 |   -0.5 |     -0.4 |    -0.4 |           -0.5 |
| Central African Rep.     |   -1.5 |   -1.4 |     -1.5 |    -1.5 |           -1.5 |
| Chad                     |   -1.4 |   -1.4 |     -1.4 |    -1.4 |           -1.4 |
| Chile                    |   -0.3 |   -0.4 |     -0.1 |    -0.0 |           -0.3 |
| China                    |   -0.6 |   -0.6 |     -0.6 |    -0.6 |           -0.6 |
| Colombia                 |   -0.5 |   -0.3 |     -0.7 |    -0.9 |           -0.5 |
| Congo                    |   -0.0 |   +0.0 |     +0.1 |    -0.0 |           +0.0 |
| Costa Rica               |   +0.1 |   +0.0 |     -0.1 |    +0.0 |           +0.1 |
| Cote d’Ivoire            |   -0.5 |   -0.3 |     -0.3 |    -0.5 |           -0.5 |
| Croatia                  |   +0.2 |   +0.2 |     +0.2 |    +0.2 |           +0.3 |
| Cuba                     |   -0.1 |   -0.1 |     -0.1 |    -0.1 |           -0.0 |
| Cyprus                   |   +4.9 |   +4.8 |     +4.8 |    +4.9 |           +5.2 |
| Czechia                  |   -0.8 |   -0.4 |     -0.2 |    -0.3 |           -0.5 |
| Dem. Rep. Congo          |   -1.2 |   -1.2 |     -1.2 |    -1.2 |           -1.2 |
| Denmark                  |   +0.5 |   +0.8 |     +1.4 |    +0.8 |           -0.7 |
| Djibouti                 |   +0.5 |   +0.5 |     +0.5 |    +0.5 |           +0.4 |
| Dominican Rep.           |   -0.1 |   -0.1 |     -0.1 |    -0.1 |           -0.1 |
| Ecuador                  |   -0.1 |   +0.2 |     +0.2 |    -0.8 |           -0.1 |
| Egypt                    |   +1.0 |   +1.0 |     +1.0 |    +1.0 |           +1.1 |
| El Salvador              |   -0.5 |   -0.5 |     -0.6 |    +0.0 |           -0.5 |
| Eq. Guinea               |   +2.2 |   +2.3 |     +2.3 |    +2.2 |           +2.2 |
| Eritrea                  |   -0.6 |   -0.6 |     -0.6 |    -0.6 |           -0.7 |
| Estonia                  |   -0.7 |   -0.7 |     -0.6 |    -0.7 |           -1.1 |
| eSwatini                 |   -0.1 |   -0.1 |     -0.1 |    -0.1 |           -0.1 |
| Ethiopia                 |   -0.5 |   -0.5 |     -0.5 |    -0.5 |           -0.5 |
| Falkland Is.             |   -0.8 |   -0.7 |     -0.8 |    -0.8 |           -0.8 |
| Fiji                     |   -0.8 |   -0.8 |     -1.2 |    -0.1 |           -0.8 |
| Finland                  |   +0.3 |   +0.3 |     +0.3 |    +0.3 |           +0.1 |
| France                   |   -0.0 |   +0.0 |     +0.0 |    +0.0 |           +0.9 |
| Gabon                    |   +1.1 |   +1.1 |     +1.2 |    +1.1 |           +1.1 |
| Gambia                   |   -1.2 |   -0.2 |     -0.3 |    -1.2 |           -1.2 |
| Georgia                  |   -1.3 |   -1.3 |     -1.3 |    -1.3 |           -1.2 |
| Germany                  |   -0.1 |   -0.1 |     +0.1 |    -0.1 |           -0.2 |
| Ghana                    |   +0.7 |   +0.9 |     +0.9 |    +0.7 |           +0.6 |
| Greece                   |   +2.2 |   +2.1 |     +2.1 |    +2.1 |           +2.5 |
| Greenland                |   -0.7 |   -0.6 |     -0.6 |    -0.6 |           -0.5 |
| Guatemala                |   -0.5 |   -0.5 |     -0.6 |    -0.2 |           -0.5 |
| Guinea                   |   -1.2 |   -0.8 |     -0.8 |    -1.2 |           -1.2 |
| Guinea-Bissau            |   -1.2 |   -0.3 |     -0.4 |    -1.2 |           -1.2 |
| Guyana                   |   -0.5 |   -0.6 |     -0.5 |    -0.6 |           -0.5 |
| Haiti                    |   -0.1 |   -0.1 |     -0.1 |    -0.1 |           -0.1 |
| Honduras                 |   -0.3 |   -0.3 |     -0.5 |    -0.2 |           -0.4 |
| Hungary                  |   -0.2 |   -0.2 |     -0.1 |    -0.2 |           -0.2 |
| Iceland                  |   -0.0 |   -0.1 |     -0.1 |    -0.1 |           -1.2 |
| India                    |   +0.5 |   +0.5 |     +0.5 |    +0.5 |           +0.6 |
| Indonesia                |   -0.4 |   -0.4 |     -0.6 |    -0.4 |           -0.4 |
| Iran                     |   +0.7 |   +0.7 |     +0.7 |    +0.7 |           +0.7 |
| Iraq                     |   -0.1 |   -0.2 |     -0.2 |    -0.2 |           -0.1 |
| Ireland                  |   -0.3 |   -0.3 |     -0.4 |    -0.3 |           +1.3 |
| Israel                   |   +2.2 |   +2.1 |     +2.1 |    +2.1 |           +2.3 |
| Italy                    |   +0.6 |   +0.5 |     +0.5 |    +0.5 |           +0.7 |
| Jamaica                  |   -0.0 |   -0.0 |     -0.0 |    -0.0 |           +0.0 |
| Japan                    |   -0.4 |   -0.4 |     -0.4 |    -0.4 |           -0.4 |
| Jordan                   |   +1.4 |   +1.3 |     +1.3 |    +1.3 |           +1.5 |
| Kazakhstan               |   -3.2 |   -3.2 |     -3.2 |    -3.2 |           -3.2 |
| Kenya                    |   +0.8 |   +0.8 |     +0.8 |    +0.8 |           +0.8 |
| Kosovo                   |   +1.0 |   +1.0 |     +1.0 |    +1.0 |           +1.2 |
| Kuwait                   |   +0.0 |   +0.0 |     +0.0 |    +0.0 |           +0.0 |
| Kyrgyzstan               |   -3.1 |   -3.1 |     -3.1 |    -3.1 |           -3.1 |
| Laos                     |   +0.7 |   +0.7 |     +1.2 |    +1.3 |           +0.7 |
| Latvia                   |   -0.9 |   -0.8 |     -0.7 |    -0.8 |           -1.2 |
| Lebanon                  |   +2.5 |   +2.4 |     +2.4 |    +2.4 |           +2.6 |
| Lesotho                  |   -0.8 |   -0.8 |     -0.8 |    -0.8 |           -0.8 |
| Liberia                  |   -0.9 |   -0.8 |     -0.8 |    -0.9 |           -0.9 |
| Libya                    |   +1.0 |   +0.9 |     +0.9 |    +1.0 |           +1.0 |
| Lithuania                |   -0.9 |   -0.9 |     -0.8 |    -0.9 |           -1.2 |
| Luxembourg               |   -0.3 |   -0.1 |     -0.0 |    -0.1 |           +0.4 |
| Madagascar               |   -0.1 |   -0.2 |     -0.1 |    -0.2 |           -0.1 |
| Malawi                   |   -0.5 |   -0.5 |     -0.6 |    -0.5 |           -0.6 |
| Malaysia                 |   +0.0 |   +0.0 |     -0.2 |    -0.3 |           -0.0 |
| Mali                     |   -1.2 |   -1.1 |     -1.1 |    -1.2 |           -1.2 |
| Mauritania               |   -0.9 |   -1.0 |     -1.0 |    -0.9 |           -0.9 |
| Mexico                   |   -0.3 |   -0.3 |     -0.4 |    -0.3 |           -0.3 |
| Moldova                  |   -0.3 |   -0.3 |     -0.3 |    -0.3 |           -0.3 |
| Mongolia                 |   -2.1 |   -2.1 |     -2.1 |    -2.1 |           -2.1 |
| Montenegro               |   +0.7 |   +0.7 |     +0.7 |    +0.7 |           +0.9 |
| Morocco                  |   +0.9 |   +0.5 |     +0.5 |    +0.9 |           +0.9 |
| Mozambique               |   +0.0 |   +0.0 |     +0.0 |    +0.0 |           +0.0 |
| Myanmar                  |   +1.1 |   +1.1 |     +1.1 |    +1.1 |           +1.1 |
| N. Cyprus                |   +4.0 |   +3.9 |     +3.9 |    +4.0 |           +4.3 |
| Namibia                  |   -1.0 |   -1.0 |     -1.0 |    -1.0 |           -1.0 |
| Nepal                    |   -0.2 |   -0.2 |     -0.2 |    -0.2 |           -0.2 |
| Netherlands              |   -0.0 |   +0.2 |     +0.3 |    +0.2 |           +0.2 |
| New Caledonia            |   -0.3 |   -0.3 |     -0.4 |    -0.3 |           -0.3 |
| New Zealand              |   -0.7 |   -0.7 |     -0.5 |    -0.8 |           -0.7 |
| Nicaragua                |   -0.3 |   -0.3 |     -0.5 |    -0.1 |           -0.3 |
| Niger                    |   -1.1 |   -1.0 |     -1.0 |    -1.1 |           -1.1 |
| Nigeria                  |   +0.4 |   +0.6 |     +0.6 |    +0.4 |           +0.4 |
| North Korea              |   +1.1 |   +1.1 |     +1.1 |    +1.1 |           +1.2 |
| North Macedonia          |   +1.5 |   +1.5 |     +1.4 |    +1.5 |           +1.7 |
| Norway                   |   +0.8 |   +0.8 |     +0.7 |    +0.8 |           -0.0 |
| Oman                     |   +0.1 |   +0.1 |     +0.1 |    +0.1 |           +0.0 |
| Pakistan                 |   +1.7 |   +1.7 |     +1.7 |    +1.7 |           +1.8 |
| Palestine                |   +2.1 |   +2.0 |     +2.0 |    +2.1 |           +2.2 |
| Panama                   |   +0.3 |   +0.4 |     -0.2 |    -0.2 |           +0.3 |
| Papua New Guinea         |   -0.7 |   -0.7 |     -0.1 |    +0.0 |           -0.7 |
| Paraguay                 |   -0.7 |   -0.7 |     -0.8 |    -0.5 |           -0.7 |
| Peru                     |   -0.1 |   -0.1 |     +0.4 |    +0.2 |           -0.1 |
| Philippines              |   -0.2 |   -0.2 |     -0.2 |    +0.1 |           -0.2 |
| Poland                   |   -0.7 |   -0.6 |     -0.4 |    -0.6 |           -0.9 |
| Portugal                 |   +0.1 |   +0.1 |     +0.1 |    +0.1 |           -0.0 |
| Puerto Rico              |   -0.1 |   -0.1 |     -0.1 |    -0.1 |           -0.1 |
| Qatar                    |   +0.9 |   +1.0 |     +1.0 |    +0.9 |           +0.9 |
| Romania                  |   +0.2 |   +0.2 |     +0.2 |    +0.2 |           +0.3 |
| Russia                   |   -0.5 |   -0.5 |     -0.5 |    -0.5 |           -0.5 |
| Rwanda                   |   -1.3 |   -1.3 |     -1.3 |    -1.3 |           -1.3 |
| S. Sudan                 |   -1.7 |   -1.7 |     -1.7 |    -1.7 |           -1.7 |
| Saudi Arabia             |   +0.0 |   +0.0 |     +0.0 |    +0.0 |           +0.0 |
| Senegal                  |   -1.2 |   -0.5 |     -0.5 |    -1.2 |           -1.2 |
| Serbia                   |   +0.6 |   +0.6 |     +0.6 |    +0.6 |           +0.7 |
| Sierra Leone             |   -1.1 |   -0.9 |     -0.9 |    -1.1 |           -1.1 |
| Slovakia                 |   -0.4 |   -0.4 |     -0.3 |    -0.4 |           -0.4 |
| Slovenia                 |   -0.1 |   -0.1 |     -0.1 |    -0.1 |           +0.0 |
| Solomon Is.              |   -0.9 |   -0.9 |     -0.0 |    +0.4 |           -0.9 |
| Somalia                  |   +0.5 |   +0.5 |     +0.5 |    +0.5 |           +0.5 |
| Somaliland               |   +0.7 |   +0.7 |     +0.7 |    +0.7 |           +0.6 |
| South Africa             |   -1.1 |   -1.2 |     -1.2 |    -1.1 |           -1.2 |
| South Korea              |   +0.5 |   +0.5 |     +0.5 |    +0.5 |           +0.6 |
| Spain                    |   +0.3 |   +0.3 |     +0.3 |    +0.3 |           +0.2 |
| Sri Lanka                |   -0.4 |   -0.4 |     -0.4 |    -0.4 |           -0.4 |
| Sudan                    |   -1.4 |   -1.5 |     -1.5 |    -1.4 |           -1.4 |
| Suriname                 |   -0.2 |   -0.3 |     -0.2 |    -0.3 |           -0.2 |
| Sweden                   |   +0.3 |   +0.3 |     +0.4 |    +0.3 |           -0.5 |
| Switzerland              |   -0.2 |   -0.0 |     +0.0 |    -0.0 |           +0.3 |
| Syria                    |   +1.0 |   +1.0 |     +1.0 |    +1.0 |           +1.1 |
| Taiwan                   |   +0.4 |   +0.4 |     +0.4 |    +0.4 |           +0.4 |
| Tajikistan               |   -2.4 |   -2.4 |     -2.4 |    -2.4 |           -2.3 |
| Tanzania                 |   -0.2 |   -0.2 |     -0.2 |    -0.2 |           -0.2 |
| Thailand                 |   +0.3 |   +0.3 |     +0.5 |    +0.5 |           +0.3 |
| Timor-Leste              |   -0.1 |   -0.1 |     +0.3 |    -1.3 |           -0.1 |
| Togo                     |   +1.5 |   +1.8 |     +1.8 |    +1.5 |           +1.5 |
| Trinidad and Tobago      |   +0.2 |   +0.2 |     +0.2 |    +0.1 |           +0.2 |
| Tunisia                  |   +1.0 |   +1.0 |     +1.0 |    +1.0 |           +1.0 |
| Turkey                   |   +1.8 |   +1.8 |     +1.7 |    +1.8 |           +2.0 |
| Turkmenistan             |   -1.8 |   -1.8 |     -1.8 |    -1.8 |           -1.8 |
| Uganda                   |   -1.1 |   -1.1 |     -1.1 |    -1.1 |           -1.1 |
| Ukraine                  |   -1.0 |   -1.0 |     -1.0 |    -1.0 |           -1.0 |
| United Arab Emirates     |   +1.1 |   +1.1 |     +1.1 |    +1.1 |           +1.0 |
| United Kingdom           |   -0.0 |   -0.0 |     -0.2 |    -0.0 |           +1.4 |
| United States of America |   -0.7 |   -0.6 |     -0.6 |    -0.6 |           -0.6 |
| Uruguay                  |   -0.6 |   -0.6 |     -0.5 |    -0.6 |           -0.6 |
| Uzbekistan               |   -2.6 |   -2.6 |     -2.6 |    -2.6 |           -2.6 |
| Vanuatu                  |   -0.8 |   -0.8 |     +0.6 |    +0.3 |           -0.8 |
| Venezuela                |   -0.4 |   -0.4 |     -0.4 |    -0.4 |           -0.4 |
| Vietnam                  |   +0.6 |   +0.6 |     +1.1 |    +1.2 |           +0.6 |
| W. Sahara                |   +0.0 |   -0.7 |     -0.7 |    +0.0 |           +0.0 |
| Yemen                    |   +1.0 |   +1.0 |     +1.0 |    +1.0 |           +0.9 |
| Zambia                   |   -1.0 |   -1.0 |     -1.0 |    -1.0 |           -1.0 |
| Zimbabwe                 |   -0.8 |   -0.8 |     -0.8 |    -0.8 |           -0.8 |

Angle error (degrees) of all countries

|                          | bering | africa | americas | pacific | north_atlantic |
|:-------------------------|-------:|-------:|---------:|--------:|---------------:|
| Afghanistan              |    0.5 |    0.5 |      0.5 |     0.5 |            0.5 |
| Albania                  |    1.3 |    1.3 |      1.3 |     1.3 |            1.5 |
| Algeria                  |    0.5 |    0.5 |      0.5 |     0.5 |            0.5 |
| Angola                   |    1.0 |    1.0 |      1.0 |     1.0 |            1.0 |
| Argentina                |    0.6 |    0.6 |      0.7 |     0.6 |            0.6 |
| Armenia                  |    0.8 |    0.8 |      0.8 |     0.8 |            0.8 |
| Australia                |    0.4 |    0.4 |      0.4 |     0.6 |            0.4 |
| Austria                  |    0.8 |    0.9 |      0.9 |     0.9 |            0.8 |
| Azerbaijan               |    0.8 |    0.8 |      0.8 |     0.8 |            0.8 |
| Bahamas                  |    0.3 |    0.3 |      0.3 |     0.3 |            0.3 |
| Bangladesh               |    1.1 |    1.1 |      1.1 |     1.2 |            1.1 |
| Belarus                  |    1.4 |    1.3 |      1.3 |     1.3 |            1.4 |
| Belgium                  |    0.8 |    0.9 |      0.9 |     0.9 |            0.6 |
| Belize                   |    0.2 |    0.2 |      0.3 |     0.3 |            0.2 |
| Benin                    |    0.9 |    0.9 |      0.9 |     0.9 |            0.9 |
| Bhutan                   |    0.6 |    0.6 |      0.7 |     0.7 |            0.6 |
| Bolivia                  |    0.7 |    0.7 |      0.3 |     0.7 |            0.7 |
| Bosnia and Herz.         |    1.0 |    1.0 |      1.0 |     1.0 |            1.2 |
| Botswana                 |    0.9 |    0.9 |      0.9 |     0.9 |            0.9 |
| Brazil                   |    0.5 |    0.5 |      0.5 |     0.5 |            0.5 |
| Brunei                   |    0.2 |    0.2 |      0.6 |     0.5 |            0.2 |
| Bulgaria                 |    1.3 |    1.3 |      1.4 |     1.4 |            1.3 |
| Burkina Faso             |    0.8 |    0.9 |      0.9 |     0.8 |            0.8 |
| Burundi                  |    0.9 |    0.9 |      0.9 |     0.9 |            0.9 |
| Cambodia                 |    0.2 |    0.2 |      0.3 |     0.3 |            0.2 |
| Cameroon                 |    0.7 |    0.9 |      0.7 |     0.7 |            0.7 |
| Canada                   |    0.5 |    0.6 |      0.5 |     0.5 |            0.6 |
| Central African Rep.     |    0.5 |    0.6 |      0.5 |     0.5 |            0.5 |
| Chad                     |    0.8 |    0.8 |      0.8 |     0.8 |            0.8 |
| Chile                    |    0.4 |    0.4 |      0.4 |     0.4 |            0.4 |
| China                    |    1.0 |    1.0 |      1.0 |     1.0 |            1.0 |
| Colombia                 |    0.5 |    0.5 |      0.6 |     0.5 |            0.5 |
| Congo                    |    0.5 |    0.5 |      0.6 |     0.5 |            0.5 |
| Costa Rica               |    0.5 |    0.4 |      0.5 |     0.5 |            0.5 |
| Cote d’Ivoire            |    0.5 |    0.7 |      0.7 |     0.5 |            0.5 |
| Croatia                  |    0.9 |    0.9 |      0.9 |     0.9 |            1.0 |
| Cuba                     |    0.1 |    0.1 |      0.1 |     0.1 |            0.1 |
| Cyprus                   |    1.2 |    1.2 |      1.2 |     1.2 |            1.3 |
| Czechia                  |    0.9 |    1.1 |      1.1 |     1.1 |            0.7 |
| Dem. Rep. Congo          |    0.7 |    0.7 |      0.7 |     0.7 |            0.7 |
| Denmark                  |    0.9 |    0.8 |      0.9 |     0.8 |            0.7 |
| Djibouti                 |    0.4 |    0.4 |      0.4 |     0.4 |            0.4 |
| Dominican Rep.           |    0.1 |    0.1 |      0.1 |     0.1 |            0.1 |
| Ecuador                  |    0.5 |    0.6 |      0.6 |     0.7 |            0.5 |
| Egypt                    |    0.9 |    0.9 |      0.9 |     0.9 |            0.9 |
| El Salvador              |    0.4 |    0.3 |      0.4 |     0.3 |            0.4 |
| Eq. Guinea               |    0.9 |    0.9 |      0.9 |     0.9 |            0.9 |
| Eritrea                  |    0.8 |    0.7 |      0.7 |     0.8 |            0.8 |
| Estonia                  |    1.2 |    1.1 |      1.1 |     1.2 |            1.5 |
| eSwatini                 |    0.3 |    0.3 |      0.3 |     0.3 |            0.3 |
| Ethiopia                 |    0.6 |    0.6 |      0.6 |     0.6 |            0.6 |
| Falkland Is.             |    0.5 |    0.6 |      0.4 |     0.5 |            0.5 |
| Fiji                     |    0.5 |    0.5 |      0.5 |     0.3 |            0.5 |
| Finland                  |    1.3 |    1.4 |      1.4 |     1.4 |            1.4 |
| France                   |    0.7 |    0.6 |      0.5 |     0.6 |            1.0 |
| Gabon                    |    1.0 |    1.0 |      1.0 |     1.0 |            1.0 |
| Gambia                   |    0.2 |    0.5 |      0.5 |     0.2 |            0.2 |
| Georgia                  |    0.3 |    0.4 |      0.4 |     0.3 |            0.4 |
| Germany                  |    1.3 |    1.0 |      1.0 |     1.0 |            0.5 |
| Ghana                    |    0.7 |    0.8 |      0.8 |     0.7 |            0.7 |
| Greece                   |    1.6 |    1.5 |      1.5 |     1.5 |            1.7 |
| Greenland                |    0.2 |    0.2 |      0.2 |     0.2 |            0.5 |
| Guatemala                |    0.3 |    0.2 |      0.3 |     0.2 |            0.3 |
| Guinea                   |    0.3 |    0.8 |      0.8 |     0.3 |            0.3 |
| Guinea-Bissau            |    0.1 |    0.8 |      0.8 |     0.1 |            0.1 |
| Guyana                   |    0.5 |    0.4 |      0.4 |     0.4 |            0.5 |
| Haiti                    |    0.1 |    0.1 |      0.1 |     0.1 |            0.1 |
| Honduras                 |    0.4 |    0.4 |      0.4 |     0.3 |            0.4 |
| Hungary                  |    1.0 |    1.2 |      1.2 |     1.2 |            1.0 |
| Iceland                  |    0.3 |    0.2 |      0.3 |     0.3 |            0.2 |
| India                    |    1.4 |    1.4 |      1.4 |     1.4 |            1.4 |
| Indonesia                |    0.4 |    0.4 |      0.4 |     0.5 |            0.4 |
| Iran                     |    1.6 |    1.6 |      1.6 |     1.6 |            1.6 |
| Iraq                     |    1.9 |    1.9 |      1.9 |     1.9 |            1.9 |
| Ireland                  |    0.1 |    0.1 |      0.1 |     0.1 |            0.6 |
| Israel                   |    1.9 |    1.8 |      1.8 |     1.8 |            1.9 |
| Italy                    |    0.8 |    0.7 |      0.6 |     0.7 |            0.9 |
| Jamaica                  |    0.1 |    0.2 |      0.1 |     0.2 |            0.2 |
| Japan                    |    0.2 |    0.2 |      0.2 |     0.2 |            0.2 |
| Jordan                   |    2.0 |    2.0 |      2.0 |     2.0 |            2.0 |
| Kazakhstan               |    0.9 |    0.9 |      0.9 |     0.9 |            0.9 |
| Kenya                    |    0.6 |    0.6 |      0.6 |     0.6 |            0.6 |
| Kosovo                   |    1.3 |    1.3 |      1.3 |     1.3 |            1.4 |
| Kuwait                   |    1.8 |    1.8 |      1.8 |     1.8 |            1.9 |
| Kyrgyzstan               |    0.6 |    0.6 |      0.5 |     0.5 |            0.5 |
| Laos                     |    1.0 |    1.0 |      1.0 |     1.0 |            1.0 |
| Latvia                   |    1.2 |    1.1 |      1.1 |     1.1 |            1.4 |
| Lebanon                  |    1.7 |    1.6 |      1.6 |     1.6 |            1.7 |
| Lesotho                  |    0.2 |    0.2 |      0.2 |     0.2 |            0.2 |
| Liberia                  |    0.4 |    0.7 |      0.7 |     0.4 |            0.4 |
| Libya                    |    0.8 |    0.8 |      0.8 |     0.8 |            0.8 |
| Lithuania                |    1.2 |    1.1 |      1.1 |     1.1 |            1.3 |
| Luxembourg               |    1.0 |    0.9 |      0.9 |     0.9 |            0.7 |
| Madagascar               |    0.4 |    0.4 |      0.4 |     0.4 |            0.4 |
| Malawi                   |    0.3 |    0.3 |      0.3 |     0.3 |            0.3 |
| Malaysia                 |    0.4 |    0.4 |      0.5 |     0.4 |            0.4 |
| Mali                     |    0.6 |    0.7 |      0.7 |     0.6 |            0.6 |
| Mauritania               |    0.4 |    0.3 |      0.3 |     0.4 |            0.4 |
| Mexico                   |    0.6 |    0.6 |      0.5 |     0.5 |            0.6 |
| Moldova                  |    1.3 |    1.3 |      1.3 |     1.3 |            1.2 |
| Mongolia                 |    0.5 |    0.5 |      0.5 |     0.5 |            0.5 |
| Montenegro               |    1.2 |    1.1 |      1.1 |     1.1 |            1.3 |
| Morocco                  |    0.8 |    0.6 |      0.6 |     0.8 |            0.8 |
| Mozambique               |    0.6 |    0.6 |      0.6 |     0.6 |            0.6 |
| Myanmar                  |    1.5 |    1.5 |      1.5 |     1.5 |            1.5 |
| N. Cyprus                |    1.1 |    1.0 |      1.0 |     1.0 |            1.1 |
| Namibia                  |    0.7 |    0.7 |      0.7 |     0.7 |            0.7 |
| Nepal                    |    1.0 |    1.0 |      1.0 |     1.0 |            1.1 |
| Netherlands              |    0.7 |    1.0 |      1.0 |     1.0 |            0.3 |
| New Caledonia            |    0.2 |    0.2 |      0.7 |     0.3 |            0.2 |
| New Zealand              |    0.2 |    0.2 |      0.3 |     0.2 |            0.2 |
| Nicaragua                |    0.5 |    0.4 |      0.5 |     0.5 |            0.5 |
| Niger                    |    1.1 |    1.2 |      1.2 |     1.1 |            1.1 |
| Nigeria                  |    0.9 |    1.0 |      0.9 |     0.9 |            0.9 |
| North Korea              |    0.6 |    0.6 |      0.6 |     0.6 |            0.6 |
| North Macedonia          |    1.5 |    1.5 |      1.4 |     1.5 |            1.6 |
| Norway                   |    0.9 |    0.9 |      0.9 |     0.9 |            1.1 |
| Oman                     |    0.2 |    0.2 |      0.2 |     0.2 |            0.2 |
| Pakistan                 |    1.2 |    1.2 |      1.2 |     1.2 |            1.2 |
| Palestine                |    2.0 |    2.0 |      2.0 |     2.0 |            2.0 |
| Panama                   |    0.8 |    0.6 |      0.8 |     0.5 |            0.9 |
| Papua New Guinea         |    0.3 |    0.3 |      0.3 |     0.9 |            0.3 |
| Paraguay                 |    0.9 |    0.9 |      0.8 |     1.0 |            0.9 |
| Peru                     |    0.7 |    0.7 |      0.7 |     0.6 |            0.7 |
| Philippines              |    0.4 |    0.4 |      0.4 |     0.5 |            0.4 |
| Poland                   |    1.3 |    1.2 |      1.2 |     1.2 |            0.9 |
| Portugal                 |    0.2 |    0.2 |      0.2 |     0.2 |            0.1 |
| Puerto Rico              |    0.1 |    0.1 |      0.1 |     0.1 |            0.1 |
| Qatar                    |    1.1 |    1.1 |      1.1 |     1.1 |            1.2 |
| Romania                  |    1.3 |    1.3 |      1.4 |     1.3 |            1.2 |
| Russia                   |    1.1 |    1.0 |      1.0 |     1.0 |            1.1 |
| Rwanda                   |    0.9 |    0.9 |      0.9 |     0.9 |            0.9 |
| S. Sudan                 |    0.3 |    0.3 |      0.3 |     0.3 |            0.3 |
| Saudi Arabia             |    1.1 |    1.1 |      1.1 |     1.1 |            1.2 |
| Senegal                  |    0.2 |    0.4 |      0.4 |     0.2 |            0.2 |
| Serbia                   |    1.2 |    1.2 |      1.3 |     1.2 |            1.3 |
| Sierra Leone             |    0.3 |    0.9 |      0.9 |     0.3 |            0.3 |
| Slovakia                 |    1.0 |    1.2 |      1.2 |     1.2 |            0.9 |
| Slovenia                 |    0.8 |    0.8 |      0.8 |     0.8 |            0.9 |
| Solomon Is.              |    0.4 |    0.4 |      0.2 |     0.6 |            0.4 |
| Somalia                  |    0.8 |    0.8 |      0.8 |     0.8 |            0.8 |
| Somaliland               |    0.8 |    0.8 |      0.8 |     0.8 |            0.8 |
| South Africa             |    0.4 |    0.4 |      0.4 |     0.4 |            0.4 |
| South Korea              |    0.2 |    0.2 |      0.2 |     0.2 |            0.2 |
| Spain                    |    0.3 |    0.3 |      0.3 |     0.3 |            0.2 |
| Sri Lanka                |    0.1 |    0.1 |      0.1 |     0.1 |            0.1 |
| Sudan                    |    0.5 |    0.5 |      0.5 |     0.5 |            0.6 |
| Suriname                 |    0.6 |    0.6 |      0.6 |     0.5 |            0.6 |
| Sweden                   |    0.9 |    1.0 |      1.0 |     1.0 |            1.2 |
| Switzerland              |    1.1 |    0.7 |      0.7 |     0.7 |            0.9 |
| Syria                    |    1.6 |    1.6 |      1.6 |     1.6 |            1.7 |
| Taiwan                   |    0.6 |    0.6 |      0.5 |     0.5 |            0.6 |
| Tajikistan               |    0.5 |    0.5 |      0.4 |     0.4 |            0.4 |
| Tanzania                 |    0.7 |    0.7 |      0.7 |     0.7 |            0.7 |
| Thailand                 |    0.8 |    0.8 |      0.8 |     0.8 |            0.8 |
| Timor-Leste              |    0.2 |    0.2 |      0.3 |     0.5 |            0.2 |
| Togo                     |    0.9 |    1.0 |      1.0 |     0.9 |            0.9 |
| Trinidad and Tobago      |    0.6 |    0.5 |      0.6 |     0.6 |            0.6 |
| Tunisia                  |    0.9 |    0.8 |      0.8 |     0.9 |            0.9 |
| Turkey                   |    0.9 |    0.9 |      0.9 |     0.9 |            0.9 |
| Turkmenistan             |    0.8 |    0.8 |      0.8 |     0.8 |            0.8 |
| Uganda                   |    0.6 |    0.6 |      0.6 |     0.6 |            0.6 |
| Ukraine                  |    1.3 |    1.3 |      1.3 |     1.3 |            1.2 |
| United Arab Emirates     |    0.8 |    0.8 |      0.9 |     0.8 |            0.8 |
| United Kingdom           |    0.4 |    0.3 |      0.2 |     0.3 |            0.8 |
| United States of America |    0.5 |    0.4 |      0.4 |     0.4 |            0.4 |
| Uruguay                  |    0.2 |    0.2 |      0.3 |     0.3 |            0.2 |
| Uzbekistan               |    0.8 |    0.8 |      0.8 |     0.7 |            0.7 |
| Vanuatu                  |    0.5 |    0.5 |      0.4 |     0.6 |            0.5 |
| Venezuela                |    0.4 |    0.4 |      0.4 |     0.3 |            0.4 |
| Vietnam                  |    0.6 |    0.6 |      0.7 |     0.7 |            0.6 |
| W. Sahara                |    0.4 |    0.4 |      0.4 |     0.4 |            0.4 |
| Yemen                    |    0.6 |    0.6 |      0.6 |     0.6 |            0.6 |
| Zambia                   |    0.9 |    0.9 |      0.9 |     0.9 |            0.9 |
| Zimbabwe                 |    0.7 |    0.7 |      0.7 |     0.7 |            0.7 |

## Europe and Africa are cut apart

To flatten the land without cutting it, some parts have to be stretched,
and others compressed. With the default settings of
[`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md), Spain
and Portugal are too large for this reason. In the nets of
[`mh_net_world()`](https://10mapz.com/myriahedral/reference/mh_net_world.md),
Europe and Africa are cut apart in the Mediterranean Sea, from the
Strait of Gibraltar to the sea near Egypt. Africa is still attached to
Asia. This solves most of the problem:

``` r

europe = function(level, heal) {
    mh_net(mh_mesh(level = level), center = c(10, 50), angle = 20, heal = heal)
}
settings = list(
    `mh_net(), no healing` = europe(4, 0),
    `mh_net()` = europe(4, 0.3),
    `mh_net(), level = 5, heal = 0.1` = europe(5, 0.1),
    `mh_net_world()` = nets$bering)
```

| Net | Spain | Portugal | Denmark | Switzerland | All land | Mean area error | Split countries |
|:---|:---|:---|:---|:---|:---|:---|---:|
| mh_net(), no healing | -0.1% | -0.1% | -0.1% | -0.1% | -0.1% | 0.1% | 133 |
| mh_net() | +3.6% | +8.2% | +1.5% | -6.0% | -2.1% | 2.3% | 0 |
| mh_net(), level = 5, heal = 0.1 | +3.3% | +3.7% | +10.4% | +0.3% | -0.5% | 0.9% | 1 |
| mh_net_world() | +0.3% | +0.1% | +0.5% | -0.2% | -0.5% | 0.7% | 0 |

Without healing, all areas are right, but most countries are cut. A
finer mesh and less healing reduce the mean error, but hardly the error
of Spain. The cut does.

The Strait of Gibraltar is much narrower than the faces of the mesh.
Therefore, the mesh is rotated such that one of its edges runs exactly
through the strait. The region, with the edges of the net in red:

``` r

region = sf::st_as_sfc(sf::st_bbox(c(xmin = -14, ymin = 28, xmax = 38, ymax = 48), crs = 4326))
tm_shape(mh_outline(nets$africa), bbox = sf::st_bbox(mh_unfold(region, nets$africa))) +
    tm_polygons(fill = "#DCEAF5", col = "#C0392B", lwd = 1.5) +
tm_shape(World) +
    tm_polygons(fill = "#F5EAC8", col = "grey50", lwd = 0.5) +
    tm_crs(nets$africa) +
    tm_layout(frame = FALSE)
```

![](choropleth_nets_files/figure-html/mediterranean-1.png)

## Make your own layout

The cuts follow from the land polygons in `mh_weights(land = )`. You can
change them by adding a *bridge* (a polygon in the ocean, which is then
not cut), and by removing a *gap* (a strait or isthmus, which can then
be cut). The continents should form a tree, not a ring: when you add a
bridge between Africa and South America, open the Bering Strait.
Otherwise the ring is glued, and the land is deformed a lot. For
example:

``` r

poly = function(...) {
    m = matrix(c(...), ncol = 2, byrow = TRUE)
    sf::st_sfc(sf::st_polygon(list(rbind(m, m[1, ]))), crs = 4326)
}
bridge = poly(-36, -6, -8, 5, -12, 12, -36, 2)            # Brazil - West Africa
gap = poly(-171, 63, -166.5, 63, -166.5, 69, -171, 69)    # Bering Strait

g = function(x) s2::s2_union_agg(s2::as_s2_geography(x))
land = s2::s2_union(s2::s2_difference(g(mh_land), g(gap)), g(bridge))
land = sf::st_as_sfc(s2::s2_rebuild(land, options = s2::s2_options(dimensions = "polygon")))
net = mh_net(mh_mesh(level = 5), mh_weights(land = land), center = c(15, 5))
```

Check the result with
[`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md). We
did not manage to put America between Africa and Eurasia in this way:
the Suez isthmus and the straits around it are too narrow for the mesh,
so either countries such as Egypt are split, or the areas are far off.

## Summary

- Use
  [`mh_net_world()`](https://10mapz.com/myriahedral/reference/mh_net_world.md)
  for a world choropleth. Choose the corner for the legend with
  `legend`, and the orientation of the page with `page`.
- Leave out the ocean, and use `land_only = TRUE`, to make the countries
  as large as possible.
- Use `layout` to put another part of the world in the middle.
- Islands far away from the main land, and overseas territories
  (e.g. Svalbard and French Guiana), can be placed apart from the rest
  of the country.
- Check the distortion of the countries of interest with
  [`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md).
