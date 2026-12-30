# Which way is up?

``` r

library(myriahedral)
library(tmap)
data(World)
# without Antarctica and the French Southern Territories
World = World[!World$iso_a3 %in% c("ATA", "ATF"), ]
```

A myriahedral map can be rotated freely, and north points in a different
direction on each continent. Is that a problem? This article looks at
how maps were oriented in the past, and then selects five world maps
that show what is possible.

## North was not always up

Today, north is at the top of almost every map. In the past, it depended
on where and why a map was made:

| Where and when | At the top | Example |
|:---|:---|:---|
| China, 2nd century BC | South | [Silk map from Mawangdui](https://babelstone.co.uk/China/MawangduiMaps.html), from a tomb of 168 BC |
| Alexandria, 2nd century | Probably north | [Ptolemy’s world map](https://en.wikipedia.org/wiki/South-up_map_orientation), known from later copies |
| Islamic world, Middle Ages | Often south | [World map of al-Idrisi](https://blogs.loc.gov/loc/2021/08/the-islamic-world-map-of-1154/), 1154 |
| Europe, Middle Ages | Often east | [Ebstorf map](https://en.wikipedia.org/wiki/Ebstorf_Map) and [Hereford map](https://en.wikipedia.org/wiki/Hereford_Mappa_Mundi) |
| Japan, until the 19th century | Often no single direction | [Maps to be viewed from all sides](https://en.wikipedia.org/wiki/Japanese_maps), lying on the floor |
| Colonial North America, 17th century | Sometimes west | [Virginia by John Smith](https://encyclopediavirginia.org/entries/smith-map/), 1612 |
| Australia, 1979 | South | [McArthur’s Universal Corrective Map](https://en.wikipedia.org/wiki/South-up_map_orientation) |

These are examples, not strict rules: medieval world maps exist with
each of the four directions at the top. The direction often had a
meaning. On the map of al-Idrisi, Mecca is near the top. The map of John
Smith shows the coast as seen from a ship that arrives from the
Atlantic. And McArthur placed Australia at the top in response to the
jokes about “Down Under”.

In Europe, north became the standard from the late 15th century onwards.
The compass and the rediscovery of Ptolemy are often mentioned as
reasons, but [it is still
debated](https://warontherocks.com/mid-afternoon-map-why-north-is-up-and-who-really-knows/).
So north up is a convention, not a property of the earth.

## Two choices: the layout and the rotation

Two things determine what a map of
[`mh_net_world()`](https://10mapz.com/myriahedral/reference/mh_net_world.md)
looks like.

**The layout** determines where the earth is cut open. The map is one
piece of paper, so America has to be attached to the rest of the world
somewhere. The red lines show where:

    #> Linking to GEOS 3.14.1, GDAL 3.12.2, PROJ 9.7.1; sf_use_s2() is TRUE

![](which_way_up_files/figure-html/layouts-1.png)

The names of the layouts refer to this connection (`"bering"`, for the
Bering Strait), or to what ends up in the middle (`"africa"` and
`"pacific"`). The shapes of the continents are almost the same; they are
only arranged differently. There are two more layouts, see the article
“Nets for choropleths”.

**The rotation** turns the whole map, like a sheet of paper on a table.
It changes neither the cuts nor the shapes. By default,
[`mh_net_world()`](https://10mapz.com/myriahedral/reference/mh_net_world.md)
chooses the angle for which the land is large and the legend fits in the
corner of your choice.

### Does the corner of the legend matter?

These are the angles for a map of the land:

| Layout  | Page      | topleft | topright | bottomleft | bottomright |
|:--------|:----------|--------:|---------:|-----------:|------------:|
| bering  | landscape |     199 |      199 |         19 |          19 |
| bering  | portrait  |     289 |      299 |        119 |         109 |
| africa  | landscape |     187 |      351 |        171 |           7 |
| africa  | portrait  |      85 |       88 |        268 |         265 |
| pacific | landscape |      19 |      173 |        353 |         199 |
| pacific | portrait  |     267 |      280 |        100 |          87 |

- In the layout `"bering"`, the land has the shape of a T. There is
  space on both sides of the stem, so for a landscape page it does not
  matter whether the legend is on the left or on the right. For a
  portrait page, it hardly matters.
- The land in the other layouts has a different shape. There, left or
  right does matter for a landscape page.
- Opposite corners always differ by 180 degrees: it is the same map,
  upside down.

## Five maps

We selected five maps with these criteria: the land fills the page well,
there is space for a legend, and each map tells something different
about orientation. The arrows point to the north.

### 1. The signature map

``` r

mh_net_world(land_only = TRUE)
```

![](which_way_up_files/figure-html/map1-1.png)

The default. The continents, except Australia, are connected via land,
or nearly so. In Asia, east is up, as on many medieval maps.

### 2. Asia and Australia upright

``` r

mh_net_world(page = "portrait", legend = "topleft", land_only = TRUE)
```

![](which_way_up_files/figure-html/map2-1.png)

The same net as map 1, rotated for a portrait page. North is up in Asia
and Australia, and America is on top, more or less upside down.

### 3. The other way around

``` r

mh_net_world(page = "portrait", legend = "bottomright", land_only = TRUE)
```

![](which_way_up_files/figure-html/map3-1.png)

Map 2, upside down. Australia is at the top with south up, as on
McArthur’s map, and in Asia, south is up as well. America is now closer
to upright.

### 4. The familiar map

``` r

mh_net_world("africa", land_only = TRUE)
```

![](which_way_up_files/figure-html/map4-1.png)

America is now attached to Africa instead of Russia. This map resembles
a conventional world map: north is (almost) up in Europe, Africa and
America. Asia and Australia are tilted.

### 5. The Pacific in the middle

``` r

mh_net_world("pacific", land_only = TRUE)
```

![](which_way_up_files/figure-html/map5-1.png)

America is now attached to New Guinea, and placed on the right. North is
(almost) up in Asia, Australia and America, while Europe and Africa are
tilted. The price is the empty space of the Pacific Ocean.

### Which direction is up?

The direction that is up in the middle of each continent:

| Map | Europe | Asia | Africa | North America | South America | Australia |
|:---|:---|:---|:---|:---|:---|:---|
| 1\. Signature | NE | E | NE | SW | SW | E |
| 2\. Asia and Australia upright | NW | N | NW | SE | SE | N |
| 3\. The other way around | SE | S | SE | NW | NW | S |
| 4\. Familiar | N | NE | N | N | N | NE |
| 5\. Pacific | NW | N | NW | N | N | N |

Maps 1, 2 and 3 are one and the same net. Only the rotation differs.

The layouts `"americas"` and `"north_atlantic"` are not in this
selection. With the first, the land is very wide, with much empty space.
With the second, all continents are tilted.

## Summary

- North up is a convention. Many historic maps had another direction at
  the top.
- Choose a layout for what should be in the middle, and a rotation for
  the page and the legend.
- Use map 1 if you need one map, and maps 2 and 3 side by side to show
  that there is no fixed “up”.
- Use map 4 for readers who expect a conventional world map.
