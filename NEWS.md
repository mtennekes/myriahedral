# myriahedral 0.1.0

- First release: myriahedral nets from Platonic solids, optionally subdivided, with weights that keep the land or the oceans intact. See the article "Myriahedral projections" on the package website.
- Spatial objects are unfolded with `mh_unfold()`, and nets can be used as map projection in **tmap** (version 4.5 or later).
- `mh_plot_fold()` shows how a net is unfolded, with the inside of the faces darker, and optionally with the cuts highlighted.
- `mh_unfold()`, `mh_outline()` and `mh_graticule()` can also place spatial objects on the polyhedron while it is unfolded, e.g. for animations.
- In **tmap**, the unfolding can be animated with `tm_crs(mh_net(), animate = TRUE)`.
- During the unfolding, hidden parts are removed, and the inside of the faces can be shown with the `side` argument of `mh_unfold()` and `mh_outline()`; in **tmap**, it is shown darker.
- `mh_cuts()` shows which countries (or other polygons) are split by the cuts or inflated by healing, and `mh_weights(protect = )` routes the cuts around them. See the article "Thematic world maps" on the package website.
- By default, `mh_net()` glues the slits and the cuts through the land, and relaxes the net, so that the land is not cut at all; `heal_method = "fill"` keeps the faces rigid. See `?mh_net`.
- `mh_net(angle = )` rotates the net, e.g. to fit a landscape page.
- `mh_net_world()` creates nets for world choropleths, with space for a legend in a corner. See the article "Nets for choropleths" on the package website.
- `mh_net_world(land_only = TRUE)` makes the land larger, for maps without the ocean. See `?mh_net_world`.
- `mh_cuts()` also returns the angle distortion of each country. See `?mh_cuts`.
- New articles on the package website: "Thematic world maps", "Nets for choropleths", "Which way is up?" and "Ocean maps".
