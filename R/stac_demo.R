# ThEO STAC demo in R
# Retrieves crop type maps from the ThEO STAC API, stacks them into a
# multi-layer raster (a simple data cube) and animates them as a GIF.

library(rstac)
library(terra)
library(magick)   # only needed for the GIF in step 7

# --- Step 1: Connect to the STAC API ---------------------------------------
STAC_ENDPOINT <- "https://eodata.thuenen.de/stac/api/v1/"
COLLECTION <- "crop-type-map-latest"

catalog <- stac(STAC_ENDPOINT)

collections <- catalog |> collections() |> get_request()
cat("Available collections:\n")
for (col in collections$collections) cat(" -", col$id, "\n")

# --- Step 2: Look up the crop types and their colors ----------------------
# Each class has a code ("value"), a name ("title") and a hex color ("color_hint").
collection <- catalog |> collections(COLLECTION) |> get_request()
classes <- collection$item_assets$data$`classification:classes`

class_table <- data.frame(
  value = vapply(classes, function(x) as.integer(x$value), integer(1)),
  title = vapply(classes, function(x) x$title, character(1)),
  color = vapply(classes, function(x) paste0("#", x$color_hint), character(1))
)

cat(sprintf("\nThe map contains %d crop types:\n", nrow(class_table)))
for (i in seq_len(nrow(class_table))) {
  cat(sprintf(" - %4d  %-30s %s\n", class_table$value[i],
              class_table$title[i], class_table$color[i]))
}

# --- Step 3: Search for the crop type maps --------------------------------
# Area of interest as c(min_lon, min_lat, max_lon, max_lat).
bbox <- c(10.231, 52.26, 10.341, 52.306)

items <- catalog |>
  stac_search(
    collections = COLLECTION,
    bbox = bbox,
    datetime = "2017-01-01T00:00:00Z/2026-12-31T23:59:59Z",
    limit = 100
  ) |>
  post_request() |>
  items_fetch()   # follow pagination so no item is missed

cat(sprintf("\nFound %d crop type maps:\n", length(items$features)))
for (item in items$features) cat(" -", item$id, "\n")

# --- Step 4: Stack the maps into a single data cube -----------------------
# The maps are Cloud Optimized GeoTIFFs. GDAL reads them remotely, so only
# the pixels inside our area of interest are downloaded.
# Sort by item id (which ends with the year) so layers are chronological.
features <- items$features[order(vapply(items$features, function(x) x$id, ""))]
years <- sub(".*-(\\d{4})$", "\\1", vapply(features, function(x) x$id, ""))
urls <- paste0("/vsicurl/", vapply(features, function(x) x$assets$data$href, ""))

# Area of interest in the native CRS of the maps (EPSG:3035, 10 m).
aoi <- ext(project(vect(cbind(c(bbox[1], bbox[3]), c(bbox[2], bbox[4])),
                          crs = "EPSG:4326"), "EPSG:3035"))

layers <- lapply(urls, function(u) crop(rast(u), aoi, snap = "out"))
cube <- rast(layers)
names(cube) <- years

cat(sprintf("\nData cube dimensions: %d rows x %d cols x %d layers\n",
            nrow(cube), ncol(cube), nlyr(cube)))

# --- Step 5: Turn the crop type colors into a color table -----------------
# Raster values are crop type codes, which are not consecutive, so we attach
# a value -> color table; code 0 is nodata and stays transparent.
coltab_df <- data.frame(value = class_table$value, color = class_table$color)
for (i in seq_len(nlyr(cube))) coltab(cube, layer = i) <- coltab_df

cat(sprintf("\nColor table with %d entries ready (crop type code -> color)\n",
            nrow(coltab_df)))

# --- Step 6: Plot one map per year ----------------------------------------
dir.create("output", showWarnings = FALSE)
png("output/crop_type_series.png", width = 1800, height = 760, res = 150)
plot(cube, legend = FALSE, axes = FALSE, nc = 5, mar = c(0.3, 0.3, 1.5, 0.3))
dev.off()
cat("\nSaved output/crop_type_series.png\n")

# --- Step 7: Animate the cube as a GIF ------------------------------------
# Render one PNG per year with the base graphics device, then let magick
# stitch the frames together.
frame_dir <- tempfile("frames")
dir.create(frame_dir)
frame_files <- file.path(frame_dir, sprintf("%s.png", years))
for (i in seq_len(nlyr(cube))) {
  png(frame_files[i], width = 800, height = round(800 * nrow(cube) / ncol(cube)) + 60)
  plot(cube[[i]], main = years[i], legend = FALSE, axes = FALSE,
       mar = c(0.5, 0.5, 2.5, 0.5), cex.main = 1.6)
  dev.off()
}
gif <- image_animate(image_read(frame_files), fps = 1, optimize = TRUE)
image_write(gif, "output/crop_type_series.gif")
cat("Saved output/crop_type_series.gif\n")
