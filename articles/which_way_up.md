# Which way is up?

``` r

library(myriahedral)
library(tmap)
data(World)
# without Antarctica and the French Southern Territories
World = World[!World$iso_a3 %in% c("ATA", "ATF"), ]
```

*For whom? You wonder why north is not up in these maps, or your readers
do.*

In a myriahedral map, north points in a different direction on each
continent. Is that a problem? This article looks at how maps were
oriented in the past, and at what is possible with a myriahedral map.
For ready-to-use maps, see the article [World
maps](https://10mapz.com/myriahedral/articles/world_maps.md).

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

## One net, no fixed “up”

A myriahedral map can be rotated freely, like a sheet of paper on a
table. This changes neither the cuts nor the shapes of the countries.
These two maps are the same net, and the second is the first one upside
down. The arrows point to the north.

``` r

net_up = mh_net_world(page = "portrait", legend = "topright", land_only = TRUE)
net_down = mh_net_world(page = "portrait", legend = "bottomleft", land_only = TRUE)
c(net_up$angle, net_down$angle)
#> [1] 299 119
```

![](which_way_up_files/figure-html/two_maps-1.png)

On the left, north is up in Asia and Australia, and America is on top,
more or less upside down. On the right, Australia is at the top with
south up, as on McArthur’s map, and America is closer to upright.

## Can north be up everywhere?

Not in a myriahedral map: the continents are connected, and north turns
along the way. But it depends on the layout how much. These are the four
maps of the article [World
maps](https://10mapz.com/myriahedral/articles/world_maps.md), and the
upside-down map. The table shows which direction is up in the middle of
each continent:

| Map | Europe | Asia | Africa | North America | South America | Australia |
|:---|:---|:---|:---|:---|:---|:---|
| 1\. Signature | NE | E | NE | SW | SW | E |
| 2\. Familiar | NW | NE | N | N | N | NE |
| 3\. Pacific | NW | N | N | N | N | N |
| 4\. Portrait | NW | N | NW | SE | SE | N |
| 4\. Portrait, upside down | SE | S | SE | NW | NW | S |

- In maps 2 and 3, north (N, NE or NW) is up on each continent. Use
  these for readers who expect north to be up.
- In map 1, east is up in Asia, as on many medieval maps.
- Map 4 and its upside-down version, side by side, show that there is no
  fixed “up”.

To choose the direction yourself, use the `angle` argument of
[`mh_net_world()`](https://10mapz.com/myriahedral/reference/mh_net_world.md).
See the article [Design your own
net](https://10mapz.com/myriahedral/articles/custom_nets.md).
