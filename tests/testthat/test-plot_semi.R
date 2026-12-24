if (suggests){

  test_that("{testServer}: plot_semi module updates once it has been run", {
    common <- test_common()
    shiny::testServer(module_server("plot_semi"), args = list(common = common), {
      # error when no raster loaded
      session$setInputs(bins = "20", pal = "Greens", run = 1)
      expect_true(grepl("Please load a raster file", common$logger()))

      common$raster <- raster
      common$meta$select_user$name <- "bio"

      # changing inputs does nothing until the button has been clicked
      session$setInputs(bins = "50")
      expect_null(common$histogram_semi)

      session$setInputs(run = 2)
      expect_is(common$histogram_semi, "function")
      expect_equal(common$meta$plot_semi$bins, 50)

      # after which changing inputs reruns the module
      session$setInputs(pal = "Blues")
      expect_equal(common$meta$plot_semi$pal, "Blues")
      expect_is(output$hist, "list")
    })
  })
}
