# myriahedral

Myriahedral projections in R.

The **myriahedral** package implements myriahedral projections (van
Wijk, 2008). The earth is projected on a polyhedron with many faces (a
*myriahedron*). The polyhedron is then cut open and unfolded in the
plane. Within each face, distortion of area and angles is small. The
price is a large number of interruptions. The cuts can run through the
oceans, which keeps the continents intact, or through the land, which
keeps the oceans intact.

![World map in a myriahedral projection, with the land
intact](reference/figures/land_intact.png)![World map in a myriahedral
projection, with the oceans intact](reference/figures/ocean_intact.png)

## Installation

``` r

install.packages("myriahedral")

# development version
# install.packages("remotes")
remotes::install_github("mtennekes/myriahedral")
```

Where to start:

- [World maps](https://10mapz.com/myriahedral/articles/world_maps.html)
  and [Ocean
  maps](https://10mapz.com/myriahedral/articles/ocean_maps.html):
  ready-to-use maps.
- [Design your own
  net](https://10mapz.com/myriahedral/articles/custom_nets.html): choose
  the center, rotation, layout and cuts yourself.
- [Myriahedral
  projections](https://10mapz.com/myriahedral/articles/myriahedral.html):
  how the projections work, and which families there are.
- [Which way is
  up?](https://10mapz.com/myriahedral/articles/which_way_up.html): about
  the orientation of maps.

## Usage

A map projection is a *net*, made from a mesh and edge weights. Edges
with low weights are cut:

``` r

library(myriahedral)

net = mh_net(mesh = mh_mesh("icosahedron", level = 4), weights = mh_weights("land"))
plot(net)
```

Spatial objects (**sf**) are unfolded with
[`mh_unfold()`](https://10mapz.com/myriahedral/reference/mh_unfold.md),
and can be plotted with any package:

``` r

nc = sf::st_read(system.file("shape/nc.shp", package = "sf"))
nc_unfolded = mh_unfold(nc, net)
```

The functions
[`mh_outline()`](https://10mapz.com/myriahedral/reference/mh_outline.md)
and
[`mh_graticule()`](https://10mapz.com/myriahedral/reference/mh_outline.md)
return the outline of the whole earth and the graticules, both unfolded.

### tmap

You can use a net directly as a map projection in **tmap** (version 4.5
or later). All layers and graticules are then unfolded. A mesh or
weights object also works: it is completed with the default net
components.

``` r

library(tmap)
tm_shape(World) +
  tm_polygons("continent") +
  tm_graticules() +
  tm_crs(mh_net_world()) +
  tm_layout(earth_boundary = TRUE, bg.color = "lightblue")
```

## Meshes and weights

A net is built from two ingredients that work together:

- the **mesh**
  ([`mh_mesh()`](https://10mapz.com/myriahedral/reference/mh_mesh.md)):
  the polyhedron on which the earth is projected. Available: the
  Platonic solids (`"tetrahedron"`, `"octahedron"`, `"cube"`,
  `"icosahedron"`, `"dodecahedron"`), optionally subdivided recursively.
  Planned: graticule meshes, Archimedean solids, and meshes aligned with
  the coast lines.
- the **weights**
  ([`mh_weights()`](https://10mapz.com/myriahedral/reference/mh_weights.md)):
  which edges of the mesh are cut. Available: `"land"` (keep the land
  intact), `"ocean"` (keep the oceans intact), and `"custom"` (a
  function of the edge coordinates). Planned: weights for graticule
  meshes that give polyconic, cylindric, and azimuthal layouts.

[`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md)
combines them, and unfolds the result. The families of myriahedral
projections described by van Wijk (2008) are combinations of the two:
e.g. a subdivided icosahedron with `"land"` weights, or a plain
dodecahedron. See the
[introduction](https://10mapz.com/myriahedral/articles/myriahedral.html)
for an overview.

![World map unfolded from a
dodecahedron](reference/figures/dodecahedron.png)![World map unfolded
from a cube](reference/figures/cube.png)

## References

van Wijk, J. J. (2008). Unfolding the Earth: Myriahedral Projections.
*The Cartographic Journal*, 45(1), 32–42.
<https://www.win.tue.nl/~vanwijk/myriahedral/>
