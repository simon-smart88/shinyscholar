if (suggests){
  bins <- 20

  test_that("{testServer}: plot_auto module runs automatically when a raster is loaded", {
    common <- test_common()
    shiny::testServer(module_server("plot_auto"), args = list(common = common), {
      session$setInputs(bins = "20", pal = "Greens")
      expect_null(common$histogram_auto)

      # simulate select_user loading a raster
      common$raster <- raster
      common$meta$select_user$name <- "bio"
      gargoyle::trigger("select_user")
      session$flushReact()
      expect_is(common$histogram_auto, "function")
      # metadata is stored when the plot is rendered
      expect_is(output$hist, "list")
      expect_equal(common$meta$plot_auto$bins, 20)
      expect_equal(common$meta$plot_auto$name, "bio")

      # changing inputs reruns the module
      session$setInputs(bins = "50")
      expect_is(output$hist, "list")
      expect_equal(common$meta$plot_auto$bins, 50)
    })
  })
}
