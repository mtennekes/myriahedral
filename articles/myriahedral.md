# Myriahedral projections

``` r

library(myriahedral)
```

*For whom? You want to know how myriahedral projections work, and how
the ideas of Jarke van Wijk are implemented in this package.*

If you are looking for something else:

| You want | Article |
|:---|:---|
| A ready-to-use map of countries or cities | [World maps](https://10mapz.com/myriahedral/articles/world_maps.md) |
| A map with the oceans in the middle | [Ocean maps](https://10mapz.com/myriahedral/articles/ocean_maps.md) |
| To choose the center, rotation, layout or cuts yourself | [Design your own net](https://10mapz.com/myriahedral/articles/custom_nets.md) |
| To know why north is not up | [Which way is up?](https://10mapz.com/myriahedral/articles/which_way_up.md) |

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

oldpar = par(mar = c(0, 0, 0, 0))
plot(mh_net_world())
```

![](myriahedral_files/figure-html/intro-1.png)

``` r

par(oldpar)
```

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
Slits that are almost closed are therefore closed again (*healed*): by
default, the two sides are glued and the faces around them are deformed
slightly (*relaxed*).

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

In the examples of this section, Spain is attached to Morocco: cuts
through the land are glued, and the Strait of Gibraltar is narrower than
the faces of these meshes. The nets of
[`mh_net_world()`](https://10mapz.com/myriahedral/reference/mh_net_world.md),
such as the first map of this article, are made for world maps, and have
an extra cut between Europe and Africa.

How to choose the mesh and the weights, and the other options of
[`mh_net()`](https://10mapz.com/myriahedral/reference/mh_net.md) (the
center, the angle, and how the slits are healed), is shown in the
article [Design your own
net](https://10mapz.com/myriahedral/articles/custom_nets.md).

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

net = mh_net_world()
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
    tm_polygons("income_grp", fill.legend = tm_legend("Income group", position = tm_pos_in("left", "bottom"))) +
    tm_graticules() +
    tm_crs(net) +
    tm_layout(earth_boundary = TRUE, bg.color = "lightblue", space.color = "white", frame = FALSE)
```

![](myriahedral_files/figure-html/tmap-1.png)

With `tm_crs(net, animate = TRUE)`, the unfolding is animated. The
inside of the faces is darkened, which can be changed with the
`earth_back.color` and `earth_back.alpha` options of
[`tm_layout()`](https://r-tmap.github.io/tmap/reference/tm_layout.html).
See the article [World
maps](https://10mapz.com/myriahedral/articles/world_maps.html#animation)
for an example, and also for a map with
[**ggplot2**](https://10mapz.com/myriahedral/articles/world_maps.html#ggplot2).

Nets take some time to compute. They are cached during the session, so
the same net is not computed twice.

## Reference

van Wijk, J. J. (2008). Unfolding the Earth: Myriahedral Projections.
*The Cartographic Journal*, 45(1), 32–42.
<https://doi.org/10.1179/000870408X276594>
