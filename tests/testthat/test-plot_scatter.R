if (suggests){
  sample <- 1000
  axis <- "Longitude"
  name <- "Example"

  test_that("Check plot_scatter function works as expected", {
    result <- plot_scatter(raster, sample, axis, name)
    expect_is(result, "function")

    expect_error(plot_scatter("raster", 10, axis, name), "The raster must be a SpatRaster")
    expect_error(plot_scatter(raster, "ten", axis, name), "sample must be numeric")
    expect_error(plot_scatter(raster, 10, "z", name), "axis must be either Latitude or Longitude")
    expect_error(plot_scatter(raster, 10, axis, 10), "name must be a character")
  })

  test_that("{testServer}: plot_scatter module creates a scatterplot", {
    common <- test_common()
    shiny::testServer(module_server("plot_scatter"), args = list(common = common), {
      # error when no raster loaded
      session$setInputs(sample = 500, axis = "Latitude", run = 1)
      expect_true(grepl("Please load a raster file", common$logger()))
      expect_null(common$scatterplot)

      common$raster <- raster
      common$meta$select_user$name <- "bio"
      session$setInputs(run = 2)
      expect_is(common$scatterplot, "function")
      expect_equal(common$meta$plot_scatter$sample, 500)
      expect_equal(common$meta$plot_scatter$axis, "Latitude")
      expect_equal(common$meta$plot_scatter$name, "bio")
      expect_is(output$result, "list")
      expect_equal(session$returned$save(), list(sample = 500, axis = "Latitude"))
    })
  })
}
