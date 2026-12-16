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

See the vignette “Myriahedral projections”
([`vignette("myriahedral")`](https://mtennekes.github.io/myriahedral/articles/myriahedral.md))
for how the projections work, and which families there are.

## Usage

A map projection is a *net*, made from a mesh and edge weights. Edges
with low weights are cut:

``` r

library(myriahedral)

net = mh_net(mesh = mh_mesh("icosahedron", level = 4), weights = mh_weights("land"))
plot(net)
```

Spatial objects (**sf**) are unfolded with
[`mh_unfold()`](https://mtennekes.github.io/myriahedral/reference/mh_unfold.md),
and can be plotted with any package:

``` r

nc = sf::st_read(system.file("shape/nc.shp", package = "sf"))
nc_unfolded = mh_unfold(nc, net)
```

The functions
[`mh_outline()`](https://mtennekes.github.io/myriahedral/reference/mh_outline.md)
and
[`mh_graticule()`](https://mtennekes.github.io/myriahedral/reference/mh_outline.md)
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
  tm_crs(mh_net()) +
  tm_layout(earth_boundary = TRUE, bg.color = "lightblue")
```

## Meshes and weights

A net has three components:

| Component | Function | Available | Planned |
|----|----|----|----|
| Mesh | [`mh_mesh()`](https://mtennekes.github.io/myriahedral/reference/mh_mesh.md) | Platonic solids (`"tetrahedron"`, `"octahedron"`, `"cube"`, `"icosahedron"`, `"dodecahedron"`), recursively subdivided | graticule meshes, Archimedean solids, meshes aligned with the coast lines |
| Weights | [`mh_weights()`](https://mtennekes.github.io/myriahedral/reference/mh_weights.md) | `"land"`, `"ocean"`, `"custom"` (a function of the edge coordinates) | graticule layouts: polyconic, cylindric, azimuthal |
| Unfolding | [`mh_net()`](https://mtennekes.github.io/myriahedral/reference/mh_net.md) | the `center` face, and healing of narrow slits |  |

![World map unfolded from a
dodecahedron](reference/figures/dodecahedron.png)![World map unfolded
from a cube](reference/figures/cube.png)

## References

van Wijk, J. J. (2008). Unfolding the Earth: Myriahedral Projections.
*The Cartographic Journal*, 45(1), 32–42.
<https://www.win.tue.nl/~vanwijk/myriahedral/>
