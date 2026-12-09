if (suggests){
  test_that("Check select_async function works as expected", {
    skip_on_cran()
    if (!is.null(check_live)){
      result <- select_async(poly = poly_matrix,
                             date = "2023-06-20")

      missing_values <- length(terra::values(result$raster)[terra::values(result$raster) > 1])
      non_missing_values <- length(terra::values(result$raster)[terra::values(result$raster) < 1])

      expect_is(result$raster, "SpatRaster")
      expect_true(grepl("pixels were removed", result$message))

      expect_gt(missing_values, 2000)
      expect_gt(non_missing_values, 100)

      expect_error(select_async("poly", date = "2023-06-20"), "poly must be a matrix")
      expect_error(select_async(poly_matrix, date = "2023-16-20"), "date must be a string with the format YYYY")
      expect_error(select_async(poly_matrix, date = 2023), "date must be a string with the format YYYY")

    } else {
      expect_error(select_async(poly = poly_matrix,
                                date = "2023-06-20"), "The FAPAR API is currently offline")
    }
  })

  test_that("Check select_async returns an error if the polygon is too large", {
    expect_error(select_async(poly = poly_matrix_large,
                              date = "2023-06-20"),
                 paste0("Your selected area is too large \\(\\d+ km by \\d+ km\\)",
                        " when the maximum is 200 km by 200 km\\. Please select a smaller area"))
    expect_match(select_async(poly = poly_matrix_large, date = "2023-06-20", async = TRUE),
                 "Your selected area is too large")
  })


  test_that("Check select_async returns missing values when over the sea", {
    skip_on_cran()
    if (!is.null(check_live)){
    expect_error(select_async(poly = poly_matrix_sea,
                              date = "2023-06-20"),
                 paste0("No data was found for your selected area\\. ",
                     "This could be due to cloud coverage or because the area is not over land\\."))
    }
  })

  test_that("{testServer}: select_async module returns errors before running", {
    common <- test_common()
    shiny::testServer(module_server("select_async"), args = list(common = common), {
      session$setInputs(date = as.Date("2023-06-20"), run = 1)
      expect_true(grepl("Please draw a rectangle on the map", common$logger()))
      expect_null(common$raster)
    })
  })

  test_that("{testServer}: select_async module loads data into common", {
    skip_on_cran()
    skip_if(is.null(check_live))
    common <- test_common(poly = poly_matrix)
    map <- leaflet::leafletProxy("map", session = shiny::MockShinySession$new())
    shiny::testServer(module_server("select_async"), args = list(common = common, map = map), {
      session$setInputs(date = as.Date("2023-06-20"), run = 1)
      expect_is(common$raster, "SpatRaster")
      expect_true(grepl("FAPAR data has been downloaded", common$logger()))
      expect_true(grepl("pixels were removed", common$logger()))
      expect_equal(common$meta$select_async$name, "FAPAR")
      expect_equal(common$meta$select_async$date, "2023-06-20")
      expect_equal(common$meta$select_async$poly, poly_matrix)
    })
  })
}
