# Design your own net

*For whom? The [ready-to-use
maps](https://10mapz.com/myriahedral/articles/world_maps.md) are not
quite what you need: you want to choose the rotation, the layout or the
cuts yourself, or to know how accurate the maps are.*

``` r

library(myriahedral)
library(tmap)
data(World)
# without Antarctica and the French Southern Territories
World = World[!World$iso_a3 %in% c("ATA", "ATF"), ]

col_ocean = "#4A84B8"
col_land = "#F5EAC8"
```

There are two places to start:

- [`mh_net_world()`](https://10mapz.com/myriahedral/reference/mh_net_world.md):
  nets for world maps of countries, with a few options. This is the
  easiest way, and the [first part](#adapt-a-world-net) of this article.
- [`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md): a
  net from scratch. You choose the mesh, the weights, and how the slits
  are healed. This is the [second part](#a-net-from-scratch).

## Adapt a world net

### Rotation

By default,
[`mh_net_world()`](https://10mapz.com/myriahedral/reference/mh_net_world.md)
tries all angles (in whole degrees), and selects the one for which the
map is as large as possible, given that there is space for a legend:

- `legend`: the corner for the legend (`"bottomleft"`, `"topleft"`,
  `"topright"` or `"bottomright"`);
- `page`: `"landscape"` or `"portrait"`;
- `land_only`: should the land fit the page, or the whole net? The land
  is much larger with `land_only = TRUE`, provided that you draw the map
  without the ocean and Antarctica.

Every corner is possible. Opposite corners give the same map, upside
down. To choose the rotation yourself, use `angle` (counterclockwise, in
degrees):

``` r

map_land = function(angle) {
    tm_shape(World) +
        tm_polygons(fill = col_land, col = "grey60", lwd = 0.3) +
        tm_crs(mh_net_world(angle = angle)) +
        tm_title(paste("angle =", angle), size = 1) +
        tm_layout(frame = FALSE)
}
tmap_arrange(map_land(0), map_land(45), map_land(90), ncol = 3)
```

![](custom_nets_files/figure-html/angle-1.png)

### Layout

The map is in one piece, so America has to be attached to the rest of
the world somewhere. In the default layout, `"bering"`, this is at the
Bering Strait. In the other layouts, the Bering Strait is cut, and
America is attached elsewhere, to put another part of the world in the
middle:

``` r

layouts = c("bering", "africa", "americas", "pacific", "north_atlantic")
nets = lapply(layouts, mh_net_world)
names(nets) = layouts
```

![](custom_nets_files/figure-html/layouts-1.png)

- `"bering"`: the continents are connected via land, without a detour
  through the ocean.
- `"africa"`: South America is attached to West Africa. This resembles a
  conventional world map.
- `"americas"`: as `"africa"`, but Australia is attached to South
  America. The Americas are in the middle, but the land is very wide.
- `"pacific"`: South America is attached to New Guinea, so Oceania is in
  the middle.
- `"north_atlantic"`: North America is attached to Europe, via Greenland
  and Iceland. Europe and North America are side by side, but both are
  tilted.

### How accurate are they?

``` r

area = as.numeric(sf::st_area(sf::st_transform(World, 4326)))
stats = lapply(nets, function(net) mh_cuts(World, net))
```

| Layout | America is attached via | Split countries | Mean area error | More than 5% off | Most shrunk | Most inflated | Mean angle error |
|:---|:---|---:|:---|---:|:---|:---|:---|
| bering | Alaska – Russia | 0 | 0.7% | 0 | -3.2% (Kazakhstan) | +4.9% (Cyprus) | 0.7° |
| africa | Brazil – West Africa | 0 | 0.7% | 0 | -3.2% (Kazakhstan) | +4.8% (Cyprus) | 0.7° |
| americas | Brazil – West Africa, Peru – Australia | 0 | 0.7% | 0 | -3.2% (Kazakhstan) | +4.8% (Cyprus) | 0.7° |
| pacific | New Guinea – Ecuador | 0 | 0.7% | 0 | -3.2% (Kazakhstan) | +4.9% (Cyprus) | 0.7° |
| north_atlantic | Greenland – Europe | 0 | 0.7% | 1 | -3.2% (Kazakhstan) | +5.2% (Cyprus) | 0.7° |

- *Area error*: the difference between the area of a country in the map
  and its true area. The mean is weighted by the area of the countries.
- *Angle error*: the maximum angular deformation (Tissot), averaged over
  the land. It is 0 when shapes are preserved.

The layouts are almost equally accurate. The distortion comes from
flattening the land, which is the same for each of them, and hardly from
the way in which the continents are connected. So the choice can be
based on the layout.

The two errors on the map, for the default layout (area error: green is
too large, purple is too small):

![](custom_nets_files/figure-html/distortion-1.png)

The countries of which the area is most off, over all layouts:

|            | bering | africa | americas | pacific | north_atlantic |
|:-----------|-------:|-------:|---------:|--------:|---------------:|
| Cyprus     |  +4.9% |  +4.8% |    +4.8% |   +4.9% |          +5.2% |
| N. Cyprus  |  +4.0% |  +4.0% |    +3.9% |   +4.0% |          +4.3% |
| Bangladesh |  +3.3% |  +3.3% |    +3.2% |   +3.1% |          +3.3% |
| Kazakhstan |  -3.2% |  -3.2% |    -3.2% |   -3.2% |          -3.2% |
| Kyrgyzstan |  -3.1% |  -3.1% |    -3.1% |   -3.1% |          -3.1% |
| Lebanon    |  +2.5% |  +2.4% |    +2.4% |   +2.4% |          +2.6% |
| Uzbekistan |  -2.6% |  -2.6% |    -2.6% |   -2.6% |          -2.6% |
| Greece     |  +2.2% |  +2.1% |    +2.1% |   +2.1% |          +2.5% |
| Tajikistan |  -2.4% |  -2.4% |    -2.4% |   -2.4% |          -2.3% |
| Eq. Guinea |  +2.2% |  +2.3% |    +2.3% |   +2.2% |          +2.2% |
| Israel     |  +2.2% |  +2.1% |    +2.1% |   +2.1% |          +2.3% |
| Palestine  |  +2.1% |  +2.0% |    +2.0% |   +2.0% |          +2.2% |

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
| Malawi                   |   -0.5 |   -0.5 |     -0.6 |    -0.5 |           -0.5 |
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
| N. Cyprus                |   +4.0 |   +4.0 |     +3.9 |    +4.0 |           +4.3 |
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
| Palestine                |   +2.1 |   +2.0 |     +2.0 |    +2.0 |           +2.2 |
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

## A net from scratch

[`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md) has
three ingredients: the mesh, the weights, and the way in which the slits
are healed. How these work is explained in the article [Myriahedral
projections](https://10mapz.com/myriahedral/articles/myriahedral.md).

### Mesh and weights

For a map of the countries, the cuts should run through the oceans. This
is what `mh_weights("land")` (the default) does. For a map of the
oceans, use `mh_weights("ocean")`.

The mesh is less important. The default, an icosahedron subdivided four
times (5120 faces), is a good choice: the distortion within the faces is
already small, and the map has a manageable number of interruptions. A
finer mesh (level 5) has even less distortion, but is slower, and has
more slits. Other polyhedra (an octahedron at level 5, a dodecahedron at
level 3) give similar results.

### Orientation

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
Pacific, the Americas are on the other side. Note that Spain is attached
to Morocco in these nets, unlike in those of
[`mh_net_world()`](https://10mapz.com/myriahedral/reference/mh_net_world.md).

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

![](custom_nets_files/figure-html/orientation-1.png)

### Which countries are cut?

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

![](custom_nets_files/figure-html/cuts_map-1.png)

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

### Healing

A slit is healed when its gap is smaller than `heal` times the edge
length (by default `0.3`). There are two methods to heal a slit
(`heal_method`): filling and relaxing (the default).

#### Filling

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
#> 1  0.0   133        0         1      1.00
#> 2  0.1    23        2         1      1.30
#> 3  0.3    14        3         1      1.30
#> 4  0.5     7        5         1      1.87
```

Here, `off_5pct` is the number of countries of which the area is more
than 5% off. With `heal = 0.5`, only 7 countries are split, but Djibouti
is almost twice as large as it should be, because a wide slit through
the Bab-el-Mandeb is filled.

#### Relaxing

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

![](custom_nets_files/figure-html/compare-1.png)

The relaxed net is no longer exactly gnomonic within each face, but the
distortion stays small, and it is spread evenly, so there are no visible
kinks.

### Europe and Africa are cut apart

To flatten the land without cutting it, some parts have to be stretched,
and others compressed. With the default settings of
[`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md), Spain
and Portugal are too large for this reason (see [Healing](#healing)). In
the nets of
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

net_africa = mh_net_world("africa", land_only = TRUE)
region = sf::st_as_sfc(sf::st_bbox(c(xmin = -14, ymin = 28, xmax = 38, ymax = 48), crs = 4326))
tm_shape(mh_outline(net_africa), bbox = sf::st_bbox(mh_unfold(region, net_africa))) +
    tm_polygons(fill = "#DCEAF5", col = "#C0392B", lwd = 1.5) +
tm_shape(World) +
    tm_polygons(fill = "#F5EAC8", col = "grey50", lwd = 0.5) +
    tm_crs(net_africa) +
    tm_layout(frame = FALSE)
```

![](custom_nets_files/figure-html/mediterranean-1.png)

### Protecting areas

With `mh_weights(protect = )`, the edges inside the given polygons get
an extra weight, so the cuts are routed around them where possible. The
cuts through protected areas are glued as well (unless
`heal_method = "fill"`). This is useful when the land is not kept
intact, as in ocean maps (see the article [Ocean
maps](https://10mapz.com/myriahedral/articles/ocean_maps.html#whale-tracks)):
protect a country, and it is not cut. Check the result with
[`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md).

### Make your own layout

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

- Start with
  [`mh_net_world()`](https://10mapz.com/myriahedral/reference/mh_net_world.md).
  Choose the corner for the legend with `legend`, the page with `page`,
  or the rotation with `angle`.
- Use `layout` to put another part of the world in the middle. The
  layouts are almost equally accurate.
- Use [`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md)
  for other meshes, other weights, or a net that is faster to compute.
- Check which countries are split, and how much their area is off, with
  [`mh_cuts()`](https://10mapz.com/myriahedral/reference/mh_cuts.md).
- Islands far away from the main land, and overseas territories
  (e.g. Svalbard and French Guiana), can be placed apart from the rest
  of the country.
