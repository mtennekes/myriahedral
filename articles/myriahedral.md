# Myriahedral projections

``` r

library(myriahedral)
```

## Why myriahedral projections?

A sphere cannot be flattened without distortion. Every map projection
makes a trade-off between preserving areas, angles (shapes), and
distances. Classic projections spread the distortion over the whole map,
so that it is acceptable in the middle and severe near the edges.

Van Wijk (2008) proposed a different trade-off. The earth is projected
on a polyhedron with many faces: a *myriahedron* (from the Greek
*myrias*, ten thousand). This polyhedron is cut open and unfolded in the
plane, like a paper model. Since each face is small and almost flat,
there is hardly any distortion within a face. The price is a map with
many interruptions. The art is to put these interruptions where they do
no harm: in the oceans for a map of the continents, or on land for a map
of the oceans.

``` r

plot(mh_net())
```

![](myriahedral_files/figure-html/intro-1.png)

## How it works

A myriahedral projection is made in four steps.

**1. Mesh.** The sphere is approximated by a polyhedron: the *mesh*. Its
vertices lie on the sphere, and its faces are flat. The finer the mesh,
the closer it is to the sphere. A fine mesh is made by *recursive
subdivision*: each triangle is split into four smaller triangles, and
the new vertices are pushed outward onto the sphere. This is repeated a
number of times (the *level*).

**2. Projection per face.** Each part of the earth is projected onto the
face that covers it, as seen from the center of the earth (the
*gnomonic* projection). This has two useful properties. First, within a
small face the projection is almost exact. Second, it maps great circles
to straight lines, and the edges of the faces are great-circle arcs. So
the projections of two neighboring faces match exactly along their
shared edge.

**3. Cutting.** A closed polyhedron cannot be laid flat, so some edges
have to be cut. Consider each face as a node in a network, connected to
its neighbors through their shared edges. The edges that are *not* cut
must connect all faces, but without forming any loop. Such a network is
called a *tree*. A loop around a vertex would force the faces around it
to lie flat, which is impossible: their angles add up to slightly less
than a full circle.

Every edge gets a *weight*: how important it is to keep it. Of all
possible trees, the one with the highest total weight is chosen (the
*maximum spanning tree*), and the remaining edges are cut. So the
weights decide where the map is interrupted.

**4. Unfolding.** Starting from one face (the *center*), the faces are
laid out one by one, each next to its parent in the tree, by rotating it
around their shared edge.

Since the cut edges must reach every vertex of the mesh, short cuts are
unavoidable also in the parts that should be kept intact. These *slits*
are very narrow: the faces around a vertex almost fill a full circle.
Slits that are almost closed are therefore closed again (*healed*):
either the gap is filled, or the two sides are glued and the faces
around it are deformed slightly (*relaxed*).

### The mesh on the earth

This is how a mesh looks in its original position, before it is
unfolded: a subdivided icosahedron with 320 faces, viewed from the
center face (left) and from the opposite side (right). The edges that
are cut are shown in red. They run through the oceans, and form a tree
themselves: a connected network without loops. On land, only short slits
are cut, one to each vertex of the mesh.

``` r

ico = mh_net(mh_mesh("icosahedron", level = 2))
oldpar = par(mfrow = c(1, 2))
mh_plot_fold(ico, t = 0, tilt = 0, col_cuts = "#C0392B", main = "front")
mh_plot_fold(ico, t = 0, tilt = 180, col_cuts = "#C0392B", main = "back")
```

![](myriahedral_files/figure-html/globe-1.png)

``` r

par(oldpar)
```

### Unfolding, step by step

[`mh_plot_fold()`](https://10mapz.com/myriahedral/reference/mh_plot_fold.md)
shows the unfolding at any stage, from the polyhedron (`t = 0`) to the
flat net (`t = 1`). The simplest case is a cube. Its six faces are
connected by five edges that are kept; the other seven edges are cut.
Each face rotates around the edge that connects it to its parent, until
it lies in the plane of the center face (here the one containing
longitude 0, latitude 0).

``` r

cube = mh_net(mh_mesh("cube", level = 0), center = c(0, 0))
oldpar = par(mfrow = c(1, 4))
for (t in c(0, 0.33, 0.67, 1)) mh_plot_fold(cube, t = t, main = paste("t =", t))
```

![](myriahedral_files/figure-html/fold-cube-1.png)

``` r

par(oldpar)
```

A subdivided icosahedron is unfolded in the same way, but with many more
faces. With `"land"` weights (the default), the cuts run through the
oceans, and the continents stay in one piece.

``` r

oldpar = par(mfrow = c(1, 4))
for (t in c(0, 0.33, 0.67, 1)) mh_plot_fold(ico, t = t, main = paste("t =", t))
```

![](myriahedral_files/figure-html/fold-ico-1.png)

``` r

par(oldpar)
```

As an animation, unfolding and folding back again:

``` r

t = (1 - cos(seq(0, pi, length.out = 30))) / 2 # slow at the start and end
for (ti in c(t, rev(t)[-c(1, 30)])) mh_plot_fold(ico, t = ti)
```

![](myriahedral_files/figure-html/fold-anim-.gif)

## Families of myriahedral projections

Van Wijk describes several families. They differ in two independent
choices: the **mesh** (which polyhedron) and the **weights** (which
edges are cut). In this package, these are specified with
[`mh_mesh()`](https://10mapz.com/myriahedral/reference/mh_mesh.md) and
[`mh_weights()`](https://10mapz.com/myriahedral/reference/mh_weights.md),
and combined in a net with
[`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md).

| Family | Mesh | Weights | In this package |
|----|----|----|----|
| Polyhedral | Platonic or Archimedean solid | any | Platonic solids |
| Recursive subdivision | subdivided polyhedron | geographic | yes |
| Graticule | cells bounded by meridians and parallels | geometric: polyconic, cylindric, azimuthal | planned |
| Geography aligned | edges follow the coast lines | geographic | planned |

### Polyhedral maps

With few faces, the result is a classic interrupted polyhedral map.
Faces are relatively large, so the distortion within a face is
noticeable, but there are only a few interruptions. Use `level = 0` to
get the plain solid:

``` r

oldpar = par(mfrow = c(1, 3), mar = c(0, 0, 2, 0))
plot(mh_net(mh_mesh("octahedron", level = 0)), main = "octahedron")
plot(mh_net(mh_mesh("cube", level = 0)), main = "cube")
plot(mh_net(mh_mesh("dodecahedron", level = 0)), main = "dodecahedron")
```

![](myriahedral_files/figure-html/polyhedra-1.png)

``` r

par(oldpar)
```

The available solids are `"tetrahedron"`, `"octahedron"`, `"cube"`,
`"icosahedron"` and `"dodecahedron"`.

### Recursive subdivision

Subdividing a polyhedron gives the true myriahedral projections. Each
level multiplies the number of faces by four: the icosahedron has 20
faces at level 0, 320 at level 2, and 5120 at level 4. More faces mean
less distortion, but also more (and smaller) interruptions.

``` r

oldpar = par(mfrow = c(1, 3), mar = c(0, 0, 2, 0))
for (level in c(1, 2, 4)) {
    plot(mh_net(mh_mesh("icosahedron", level = level)), main = paste("level", level))
}
```

![](myriahedral_files/figure-html/levels-1.png)

``` r

par(oldpar)
```

Levels 3 to 5 give good results for world maps.

### Geographic weights

The weights decide where the cuts are placed. With `mh_weights("land")`
(the default), edges on land get high weights, so the cuts run through
the oceans and the continents stay intact. Edges at sea get lower
weights the farther they are from the coast, so the cuts stay away from
the coasts. Inside the continents, edges get higher weights the farther
they are from the coast, so that the unavoidable slits remain short.

With `mh_weights("ocean")` it is the other way around: the oceans stay
intact, and the land is cut.

``` r

oldpar = par(mfrow = c(1, 2), mar = c(0, 0, 2, 0))
plot(mh_net(weights = mh_weights("land")), main = "land intact")
plot(mh_net(weights = mh_weights("ocean"), center = c(-160, -10)), main = "ocean intact")
```

![](myriahedral_files/figure-html/weights-1.png)

``` r

par(oldpar)
```

Your own weights can be specified with a function of the edge
coordinates (`mh_weights("custom", fun = ...)`), and your own land
polygons (instead of `mh_land`) with `mh_weights("land", land = ...)`.

### Graticule and geography aligned meshes (planned)

In a *graticule* mesh, the faces are bounded by meridians and parallels.
Combined with *geometric* weights, the unfolded nets resemble classic
projections. When the cells of each parallel band are kept together, and
the bands are only connected along the central meridian, the result
resembles a polyconic projection. When the cells along each meridian are
kept together (as gores), connected at the equator, it resembles a
cylindric projection, and connected at a pole, an azimuthal projection.
In a *geography aligned* mesh, the edges follow the coast lines, so that
the cuts follow the coasts exactly. These families are not available
yet.

## Other options

`center` is a point, given as longitude and latitude. The face that
contains it is the first face that is laid out (step 4), and it is
placed upright, with north up. The rest of the net is attached to it. So
`center` determines the orientation of the map, but not the cuts: nets
with different centers have the same shape, only rotated. Choose a
center in the region that matters most, so that it is shown north up.
`angle` rotates the whole net, e.g. to fit it on a landscape page.
`rotation` (in
[`mh_mesh()`](https://10mapz.com/myriahedral/reference/mh_mesh.md))
rotates the polyhedron before the earth is projected, which changes all
faces and therefore the cuts. `heal` controls which slits are closed:
those with a gap smaller than `heal` times the edge length (use `0` to
see all slits). With `heal_method = "fill"` (the default), the gaps are
filled; with `heal_method = "relax"`, the slits are glued, and the net
is relaxed. With `"relax"`, all cuts through the land are glued as well,
so that the land is not cut at all.

``` r

oldpar = par(mfrow = c(1, 3), mar = c(0, 0, 2, 0))
plot(mh_net(heal = 0), main = "heal = 0")
plot(mh_net(heal = 0.1), main = "heal = 0.1 (default)")
plot(mh_net(heal = 0.3, heal_method = "relax"), main = "heal = 0.3, relaxed")
```

![](myriahedral_files/figure-html/heal-1.png)

``` r

par(oldpar)
```

How to choose these options for a world map, and how to make sure that
countries are not cut, is shown in the article [Thematic world
maps](https://10mapz.com/myriahedral/articles/world_maps.md). Maps with
the oceans in the middle are shown in the article [Ocean
maps](https://10mapz.com/myriahedral/articles/ocean_maps.md).

Nets take a few seconds to compute. They are cached during the session,
so the same net is not computed twice.

## Unfolding spatial data

A net is a map projection. Spatial objects of class `sf` or `sfc` (with
any coordinate reference system) are unfolded with
[`mh_unfold()`](https://10mapz.com/myriahedral/reference/mh_unfold.md).
Features that are cut become multipolygons or multilines; attributes are
kept.
[`mh_outline()`](https://10mapz.com/myriahedral/reference/mh_outline.md)
and
[`mh_graticule()`](https://10mapz.com/myriahedral/reference/mh_outline.md)
return the outline of the whole earth and the graticules, both unfolded.

The package contains the land polygons of the world, `mh_land`, which
are used by default to compute the weights. In this example, these are
unfolded, together with the counties of North Carolina:

``` r

net = mh_net()
land = mh_unfold(mh_land, net)
nc = sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
nc = mh_unfold(nc, net)

oldpar = par(mar = c(0, 0, 0, 0))
plot(mh_outline(net), col = "#4A84B8", border = NA)
plot(sf::st_geometry(mh_graticule(net)), col = "white", lwd = 0.5, add = TRUE)
plot(land, col = "#F5EAC8", border = NA, add = TRUE)
plot(sf::st_geometry(nc), col = "#C0392B", border = NA, add = TRUE)
```

![](myriahedral_files/figure-html/unfold-1.png)

``` r

par(oldpar)
```

The unfolded coordinates are in meters, in a local coordinate reference
system that belongs to the net. They cannot be transformed to other
coordinate reference systems.

With `t` (from `0` to `1`), spatial objects are placed on the polyhedron
during the unfolding, as in
[`mh_plot_fold()`](https://10mapz.com/myriahedral/reference/mh_plot_fold.md).
Parts that are hidden behind other faces are removed. By default, only
the outside of the faces is kept; with `side = "both"`, also the faces
that are seen from the inside. With `mh_outline(net, t = t)` and a loop
over `t`, the unfolding can be animated with any plotting package;
`mh_outline(net, t = t, side = "inside")` can be drawn
semi-transparently on top to darken the inside.

### tmap

In **tmap** (version 4.5 or later), a net can be used as map projection
directly. All layers, as well as graticules, are unfolded:

``` r

library(tmap)
data(World)
tm_shape(World) +
    tm_polygons("continent") +
    tm_graticules() +
    tm_crs(mh_net()) +
    tm_layout(earth_boundary = TRUE, bg.color = "lightblue")
```

![](myriahedral_files/figure-html/tmap-1.png)

With `animate = TRUE`, the unfolding is animated. The animation is
configured with
[`tm_animate()`](https://r-tmap.github.io/tmap/reference/tm_animate.html)
or
[`tm_animate_fast()`](https://r-tmap.github.io/tmap/reference/tm_animate.html).
The inside of the faces is darkened, which can be changed with the
`earth_back.color` and `earth_back.alpha` options of
[`tm_layout()`](https://r-tmap.github.io/tmap/reference/tm_layout.html):

``` r

tm_shape(World) +
    tm_polygons("continent") +
    tm_graticules() +
    tm_crs(mh_net(), animate = TRUE) +
    tm_layout(earth_boundary = TRUE, bg.color = "lightblue") +
    tm_animate_fast(play = "pingpong")
```

### ggplot2

In **ggplot2** (and other packages), unfold the data first with
[`mh_unfold()`](https://10mapz.com/myriahedral/reference/mh_unfold.md).
Since **ggplot2** cannot (yet) plot data in a local coordinate reference
system, remove it with `sf::st_set_crs(x, NA)`:

``` r

library(ggplot2)
net = mh_net(center = c(10, 50), angle = 20, heal = 0.3, heal_method = "relax")
world = sf::st_set_crs(mh_unfold(World, net), NA)
outline = sf::st_set_crs(mh_outline(net), NA)
grat = sf::st_set_crs(mh_graticule(net), NA)

ggplot() +
    geom_sf(data = outline, fill = "#DCEAF5", colour = "grey60") +
    geom_sf(data = grat, colour = "white", linewidth = 0.2) +
    geom_sf(aes(fill = life_exp), data = world, colour = "grey40", linewidth = 0.1) +
    scale_fill_distiller("Life expectancy", palette = "RdYlGn", direction = 1) +
    theme_void() +
    theme(legend.position = "inside", legend.position.inside = c(0.08, 0.2))
```

![](myriahedral_files/figure-html/ggplot2-1.png)

## Reference

van Wijk, J. J. (2008). Unfolding the Earth: Myriahedral Projections.
*The Cartographic Journal*, 45(1), 32–42.
<https://doi.org/10.1179/000870408X276594>
