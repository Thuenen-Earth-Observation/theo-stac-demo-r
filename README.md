# Thünen Earth Observation (ThEO) STAC Demo in R

<p align="center">
   <img src="output/crop_type_series.gif" width="70%">
</p>

An R version of the [theo-stac-demo](https://github.com/Thuenen-Earth-Observation/theo-stac-demo) tutorial. It shows how to work with STAC (SpatioTemporal Asset Catalog) data by retrieving crop type maps from the [ThEO STAC API](https://eodata.thuenen.de), stacking them into a raster data cube and visualising them. It uses [`rstac`](https://brazil-data-cube.github.io/rstac/), [`terra`](https://rspatial.github.io/terra/) and [`magick`](https://docs.ropensci.com/magick/).

## Workflow

The script [R/stac_demo.R](R/stac_demo.R) walks through the steps and prints the result of each one:

1. Connect to the STAC API and list the available collections.
2. Look up the crop types and their colors from the collection's `classification:classes` metadata.
3. Search for crop type maps within a bounding box and time range.
4. Read the Cloud Optimized GeoTIFFs remotely (only the area of interest is downloaded) and stack them into one multi-layer `SpatRaster`.
5. Attach the official crop type colors to the layers as a color table.
6. Plot one map per year (`output/crop_type_series.png`).
7. Animate the years as a GIF (`output/crop_type_series.gif`).

The colors come straight from the dataset's own metadata, so the maps use the official crop type colors.

## Setup

You need R (>= 4.1, for the native pipe `|>`). Install the packages with:

```r
source("install.R")
```

`terra` needs GDAL and `magick` needs ImageMagick; on Linux these come as system libraries (e.g. `libgdal-dev`, `libmagick++-dev`), on Windows/macOS the CRAN binaries bundle them.

## Running the code

```bash
Rscript R/stac_demo.R
```

or open the file in RStudio / VS Code and run it step by step. Change `bbox` in step 3 to look at another region. Step 7 (GIF) is optional; delete it and the `magick` import if you only need the static plot.

## License

See [LICENSE](LICENSE). The data are provided by the Thünen Institute; see the collection metadata for license and citation.
