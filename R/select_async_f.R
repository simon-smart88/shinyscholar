#' @title Load FAPAR data from the ORNL DAAC MODIS web service asynchronously
#' @description Called by the select_async module in the example app and loads an
#'  FAPAR raster for the selected area via the
#'  \href{https://modis.ornl.gov/data/modis_webservice.html}{ORNL DAAC MODIS web service}.
#'  No account is required to access the data. This function is identical to
#'  select_query but can be run asynchronously
#' @param poly matrix. Coordinates of area to load. The area can be at most
#'  approximately 200 km by 200 km
#' @param date character. Date of image to load in `YYYY-MM-DD` format.
#' @param async logical. Whether the function is being run asynchronously
#' @examples
#' \dontrun{
#'  if (check_suggests(example = TRUE)) {
#'    poly <- matrix(c(0.5, 0.5, 1, 1, 0.5, 52, 52.5, 52.5, 52, 52), ncol = 2)
#'    colnames(poly) <- c("longitude", "latitude")
#'    date <- "2023-06-20"
#'    ras <- select_async(poly, date)
#'  } else {
#'    message('reinstall with install.packages("shinyscholar", dependencies = TRUE)
#'    to run this example')
#'  }
#'  }
#' @return A list containing:
#'  \item{raster}{a SpatRaster object when `async` is `FALSE` or a PackedSpatRaster when
#' `async` is `TRUE`}
#'  \item{message}{Information on the number of missing pixels or `NULL` if there are none}
#' @author Simon Smart <simon.smart@@cantab.net>
#' @export

select_async <- function(poly, date, async = FALSE) {
  check_suggests()

  if (!("matrix" %in% class(poly))){
    return(async |> asyncLog(type = "error", "poly must be a matrix"))
  }

  if (!is.character(date) || is.na(as.Date(date, format = "%Y-%m-%d"))) {
    return(async |> asyncLog(type = "error", "date must be a string with the format YYYY-MM-DD"))
  }

  terra_poly <- terra::vect(poly, crs = "EPSG:4326", type = "polygons")

  # data are provided in the MODIS sinusoidal projection and requests are made
  # for a distance either side of a central point, so calculate these in that
  # projection. The maximum distance permitted by the API is 100 km.
  sinusoidal <- "+proj=sinu +lon_0=0 +x_0=0 +y_0=0 +R=6371007.181 +units=m +no_defs"
  sinusoidal_extent <- terra::densify(terra_poly, 1000) |>
    terra::project(sinusoidal) |>
    terra::ext() |>
    as.vector()
  km_left_right <- ceiling((sinusoidal_extent[["xmax"]] - sinusoidal_extent[["xmin"]]) / 2000)
  km_above_below <- ceiling((sinusoidal_extent[["ymax"]] - sinusoidal_extent[["ymin"]]) / 2000)

  if (km_left_right > 100 || km_above_below > 100) {
    return(async |> asyncLog(type = "error", paste0("Your selected area is too large (", km_left_right * 2, " km by ",
                                                    km_above_below * 2, " km) when the maximum is 200 km by 200 km. ",
                                                    "Please select a smaller area")))
  }

  centre <- terra::vect(matrix(c(mean(sinusoidal_extent[c("xmin", "xmax")]),
                                 mean(sinusoidal_extent[c("ymin", "ymax")])), ncol = 2),
                        crs = sinusoidal) |>
    terra::project("EPSG:4326") |>
    terra::crds()

  # MCD15A2H is an 8-day composite starting on day-of-year 1, 9, 17... and the
  # API only matches the start date, so request the composite containing date
  doy <- as.integer(format(as.Date(date), "%j"))
  composite_date <- as.Date(date) - (doy - 1) %% 8
  modis_date <- paste0("A", format(composite_date, "%Y%j"))

  response <- tryCatch(
    httr2::request("https://modis.ornl.gov/rst/api/v1/MCD15A2H/subset") |>
      httr2::req_url_query(latitude = centre[, "y"],
                           longitude = centre[, "x"],
                           startDate = modis_date,
                           endDate = modis_date,
                           kmAboveBelow = km_above_below,
                           kmLeftRight = km_left_right,
                           band = "Fpar_500m") |>
      httr2::req_headers(Accept = "application/json") |>
      httr2::req_error(is_error = function(resp) FALSE) |>
      httr2::req_perform(),
    error = function(e) NULL
  )

  if (is.null(response) || httr2::resp_status(response) >= 500) {
    return(async |> asyncLog(type = "error", "The FAPAR API is currently offline"))
  }

  # the API returns an error when there is no data e.g. over the sea
  if (httr2::resp_status(response) != 200) {
    return(async |> asyncLog(type = "error", paste0("No data was found for your selected area. ",
                                                    "This could be due to cloud coverage or because the area is not over land.")))
  }

  # create a raster from the values. Valid values are 0 - 100 % and values
  # over 100 are used to indicate missing values
  body <- httr2::resp_body_json(response)
  raster <- terra::rast(nrows = body$nrows, ncols = body$ncols,
                        xmin = as.numeric(body$xllcorner),
                        xmax = as.numeric(body$xllcorner) + body$cellsize * body$ncols,
                        ymin = as.numeric(body$yllcorner),
                        ymax = as.numeric(body$yllcorner) + body$cellsize * body$nrows,
                        crs = sinusoidal)
  terra::values(raster) <- unlist(body$subset[[1]]$data) / 100

  # reproject and crop
  raster <- terra::project(raster, "EPSG:4326", method = "near")
  raster <- terra::crop(raster, terra_poly)

  # count missing values and log accordingly
  missing_values <- length(terra::values(raster)[terra::values(raster) > 1])
  urban <- length(terra::values(raster)[terra::values(raster) == 2.5])
  water <- length(terra::values(raster)[terra::values(raster) == 2.54])

  if (missing_values == terra::ncell(raster)) {
    return(async |> asyncLog(type = "error", paste0("No data was found for your selected area. ",
                                                    "This could be due to cloud coverage or because the area is not over land.")))
  }

  message <- NULL
  if (missing_values > 0) {
    message <- glue::glue("{missing_values} pixels were removed.")
    if (urban > 0) {
      message <- paste(message, glue::glue("{urban} pixels were removed due to urban land use."), sep = " ")
    }
    if (water > 0) {
      message <- paste(message, glue::glue("{water} pixels were removed due to water coverage."), sep = " ")
    }
  }

  # remove missing values and rescale data to 0 - 100 %
  raster <- terra::clamp(raster, upper = 1, value = FALSE) * 100
  names(raster) <- "Fpar_500m"

  # wrap the raster for transfer if running async
  if (async){
    raster <- terra::wrap(raster)
  }

  return(list(raster = raster,
              message = message))
}
