if (suggests){

  # minimal version of the COMPONENT_MODULES list created in global.R
  test_component_modules <- function(ids) {
    components <- unique(sub("_.*", "", ids))
    modules <- lapply(components, function(component) {
      component_ids <- ids[startsWith(ids, paste0(component, "_"))]
      stats::setNames(lapply(component_ids, function(id) {
        env <- new.env(parent = module_parent_env)
        sys.source(file.path(app_dir, "modules", paste0(id, ".R")), envir = env)
        qmd_function <- paste0(id, "_module_qmd")
        list(id = id,
             long_component = paste(component, "component"),
             qmd_file = file.path(app_dir, "modules", paste0(id, ".qmd")),
             qmd_function = if (exists(qmd_function, envir = env)) get(qmd_function, envir = env))
      }), component_ids)
    })
    stats::setNames(modules, components)
  }

  component_modules <- test_component_modules(
    c("select_query", "select_user", "plot_hist", "plot_scatter", "rep_renv")
  )

  used_common <- function() {
    common <- test_common()
    common$meta$select_user$path <- "bio05.tif"
    common$meta$select_user$name <- "bio"
    common$meta$plot_scatter$axis <- "Latitude"
    common$meta$plot_scatter$sample <- 500
    common$meta$plot_scatter$name <- "bio"
    common
  }

  test_that("{testServer}: rep_markdown only includes modules that have been used", {
    withr::local_dir(app_dir)
    common <- used_common()
    shiny::testServer(module_server("rep_markdown"),
                      args = list(common = common, COMPONENT_MODULES = component_modules), {
      session$setInputs(file_type = ".qmd")
      lines <- readLines(output$download)
      expect_equal(lines[2], paste0('title: "shinyscholar session ', Sys.Date(), '"'))
      # library chunk, select_user and plot_scatter
      expect_equal(sum(grepl("^```\\{r", lines)), 3)
      expect_true(any(grepl('select_user(file.path(raster_directory, "bio05.tif"))', lines, fixed = TRUE)))
      expect_true(any(grepl('plot_scatter(raster, 500, "Latitude", "bio")', lines, fixed = TRUE)))
      expect_false(any(grepl("select_query|plot_hist|renv", lines)))
      # select comes before plot
      expect_lt(grep("select_user\\(", lines), grep("plot_scatter\\(", lines))
      expect_false(any(grepl("\\{\\{|\\}\\}", lines)))
    })
  })

  test_that("{testServer}: rep_markdown puts each component in a tab", {
    withr::local_dir(app_dir)
    common <- used_common()
    shiny::testServer(module_server("rep_markdown"),
                      args = list(common = common, COMPONENT_MODULES = component_modules), {
      session$setInputs(file_type = ".qmd")
      lines <- readLines(output$download)
      expect_equal(sum(lines == "::: {.panel-tabset}"), 1)
      expect_equal(tail(lines, 1), ":::")
      # headings must follow a blank line to be rendered as tabs
      expect_true(all(lines[grep("^##", lines) - 1] == ""))
      # tabs for the introduction and the components that have been used
      expect_equal(grep("^## ", lines, value = TRUE),
                   c("## Introduction", "## select component", "## plot component"))
    })
  })

  test_that("{testServer}: rep_markdown includes rep_renv first when used", {
    withr::local_dir(app_dir)
    common <- used_common()
    common$meta$rep_renv$used <- TRUE
    shiny::testServer(module_server("rep_markdown"),
                      args = list(common = common, COMPONENT_MODULES = component_modules), {
      session$setInputs(file_type = ".qmd")
      lines <- readLines(output$download)
      expect_equal(sum(grepl("^```\\{r", lines)), 4)
      expect_lt(grep("renv::restore", lines), grep("select_user\\(", lines))
    })
  })

  test_that("{testServer}: rep_markdown renders other formats without running the code", {
    skip_if_not(quarto::quarto_available())
    skip_on_cran()
    withr::local_dir(app_dir)
    common <- used_common()
    shiny::testServer(module_server("rep_markdown"),
                      args = list(common = common, COMPONENT_MODULES = component_modules), {
      session$setInputs(file_type = ".html")
      html <- paste(readLines(output$download, warn = FALSE), collapse = "\n")
      expect_match(html, "plot_scatter")
      expect_match(html, "Plots the data on a scatter plot")
      # the code is not run (it would fail as the raster file is not
      # available) so there are no outputs
      expect_no_match(html, "cell-output")
    })
  })
}
