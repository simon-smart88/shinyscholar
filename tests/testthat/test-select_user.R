if (suggests){
  test_that("Check select_user function works as expected", {
    result <- select_user(raster_path)
    expect_is(result, "SpatRaster")

    not_raster <- list.files(system.file("extdata", package = "shinyscholar"),
                             pattern = ".R$", full.names = TRUE)
    expect_error(select_user("a.tif"), "The specified raster does not exist")
    expect_error(select_user(not_raster), "The raster must be a \\.tif")
  })

  test_that("{testServer}: select_user module loads a raster into common", {
    common <- test_common()
    shiny::testServer(module_server("select_user"), args = list(common = common), {
      # error when no file uploaded
      session$setInputs(name = "bio", run = 1)
      expect_true(grepl("Please upload a raster file", common$logger()))
      expect_null(common$raster)

      # error when no name given
      session$setInputs(raster = list(datapath = raster_path, name = basename(raster_path)),
                        name = "", run = 2)
      expect_true(grepl("Please enter a name for the raster file", common$logger()))
      expect_null(common$raster)

      session$setInputs(name = "bio", run = 3)
      expect_is(common$raster, "SpatRaster")
      expect_equal(common$meta$select_user$name, "bio")
      expect_equal(common$meta$select_user$path, basename(raster_path))
      expect_true(common$meta$select_user$used)
      expect_equal(session$returned$save(), list(name = "bio"))
    })
  })
}
