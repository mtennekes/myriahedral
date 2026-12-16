# Land polygons

The land of the world: the union of the countries of Natural Earth
(<https://www.naturalearthdata.com>, public domain), simplified
(tolerance 5 km). Used by default in
[`mh_weights()`](https://mtennekes.github.io/myriahedral/reference/mh_weights.md)
to determine where to cut.

## Usage

``` r
mh_land
```

## Format

An `sfc` object with one multipolygon, in WGS84 (EPSG:4326).

## Source

Natural Earth, via the `World` data set of the **tmap** package.
