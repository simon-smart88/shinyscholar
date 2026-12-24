if (suggests){
  bins <- 20
  palette <- "Greens"
  name <- "Example"

  test_that("Check plot_hist function works as expected", {
    result <- plot_hist(raster, bins, palette, name)
    expect_is(result, "function")

    expect_error(plot_hist("raster", 10, palette, name), "The raster must be a SpatRaster")
    expect_error(plot_hist(raster, "ten", palette, name), "bins must be numeric")
    expect_error(plot_hist(raster, 10, 10, name), "palette must be a character")
    expect_error(plot_hist(raster, 10, "x", name), "palette must be either")
    expect_error(plot_hist(raster, 10, palette, 10), "name must be a character")
  })

  test_that("{testServer}: plot_hist module creates a histogram", {
    common <- test_common()
    shiny::testServer(module_server("plot_hist"), args = list(common = common), {
      # error when no raster loaded
      session$setInputs(bins = "20", pal = "YlOrRd", run = 1)
      expect_true(grepl("Please load a raster file", common$logger()))
      expect_null(common$histogram)

      common$raster <- raster
      common$meta$select_user$name <- "bio"
      session$setInputs(run = 2)
      expect_is(common$histogram, "function")
      expect_equal(common$meta$plot_hist$bins, 20)
      expect_equal(common$meta$plot_hist$pal, "YlOrRd")
      expect_equal(common$meta$plot_hist$name, "bio")
      expect_is(output$hist, "list")
      expect_equal(session$returned$save(), list(bins = "20", pal = "YlOrRd"))
    })
  })
}
