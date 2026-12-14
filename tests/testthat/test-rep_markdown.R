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

  # wait for the report to be rendered in the background
  wait_for_render <- function(render_task, session) {
    while (shiny::isolate(render_task$status()) == "running") {
      later::run_now(0.1)
      session$flushReact()
    }
    session$flushReact()
  }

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
      session$setInputs(file_type = ".qmd", download = 1)
      lines <- readLines(output$dl_report)
      expect_equal(lines[2], paste0('title: "shinyscholar session ', Sys.Date(), '"'))
      # library chunk, two select_user chunks and plot_scatter
      expect_equal(sum(grepl("^```\\{r", lines)), 4)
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
      session$setInputs(file_type = ".qmd", download = 1)
      lines <- readLines(output$dl_report)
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
      session$setInputs(file_type = ".qmd", download = 1)
      lines <- readLines(output$dl_report)
      expect_equal(sum(grepl("^```\\{r", lines)), 5)
      expect_lt(grep("renv::restore", lines), grep("select_user\\(", lines))
    })
  })

  test_that("{testServer}: rep_markdown renders html without running the code", {
    skip_if_not(quarto::quarto_available())
    skip_on_cran()
    withr::local_dir(app_dir)
    common <- used_common()
    shiny::testServer(module_server("rep_markdown"),
                      args = list(common = common, COMPONENT_MODULES = component_modules), {
      session$setInputs(file_type = ".html", render = FALSE, download = 1)
      wait_for_render(render_task, session)
      expect_match(report_file(), "\\.html$")
      html <- paste(readLines(output$dl_report, warn = FALSE), collapse = "\n")
      expect_match(html, "plot_scatter")
      # the code is not folded
      expect_no_match(html, "View code")
      expect_match(html, "Plots the data on a scatter plot")
      # the code is not run (it would fail as the raster file is not
      # available) so there are no outputs
      expect_no_match(html, "cell-output")
    })
  })

  test_that("{testServer}: rep_markdown renders html with outputs using cached objects", {
    skip_if_not(quarto::quarto_available())
    skip_on_cran()
    withr::local_dir(app_dir)
    common <- used_common()
    common$meta$rep_renv$used <- TRUE
    common$raster <- raster
    shiny::testServer(module_server("rep_markdown"),
                      args = list(common = common, COMPONENT_MODULES = component_modules), {
      session$setInputs(file_type = ".html", render = TRUE, download = 1)
      wait_for_render(render_task, session)
      html <- paste(readLines(output$dl_report, warn = FALSE), collapse = "\n")
      # the code runs using the cached raster, as bio05.tif is not available
      expect_match(html, "cell-output")
      expect_match(html, "View code")
      expect_match(html, "plot_scatter")
      # renv is not restored when running the code
      expect_no_match(html, "renv::restore")
      expect_no_match(html, "session_objects.rds")
    })
  })

  test_that("{testServer}: rep_markdown reports errors when rendering", {
    skip_if_not(quarto::quarto_available())
    skip_on_cran()
    withr::local_dir(app_dir)
    common <- used_common()
    shiny::testServer(module_server("rep_markdown"),
                      args = list(common = common, COMPONENT_MODULES = component_modules), {
      # the raster is not cached and bio05.tif is not available so the code fails
      session$setInputs(file_type = ".html", render = TRUE, download = 1)
      expect_warning(wait_for_render(render_task, session), "An error occurred when invoking the ExtendedTask")
      expect_equal(shiny::isolate(render_task$status()), "error")
      expect_true(grepl("An error occurred trying to produce the report", common$logger()))
      expect_null(report_file())
    })
  })

  test_that("{testServer}: rep_markdown waits for running tasks", {
    withr::local_dir(app_dir)
    common <- used_common()
    common$tasks$select_async <- list(status = function() "running")
    shiny::testServer(module_server("rep_markdown"),
                      args = list(common = common, COMPONENT_MODULES = component_modules), {
      session$setInputs(file_type = ".qmd", download = 1)
      expect_true(grepl("Please wait for all analyses to finish", common$logger()))
      expect_null(report_file())
    })
  })

  test_that("cache_report_objects saves objects and stops the chunks that create them running", {
    env <- new.env(parent = module_parent_env)
    sys.source(file.path(app_dir, "modules", "rep_markdown.R"), envir = env)
    report_dir <- withr::local_tempdir()
    qmd <- c("```{r}", "library(terra)", "```", "",
             "```{r}", "raster <- select_user('bio05.tif')", "```", "",
             "```{r}", "raster_name <- 'bio'", "```")

    common <- test_common()
    # objects that don't exist are not cached
    expect_equal(env$cache_report_objects(qmd, common, "raster", report_dir), qmd)
    expect_false(file.exists(file.path(report_dir, "session_objects.rds")))

    common$raster <- raster
    result <- env$cache_report_objects(qmd, common, "raster", report_dir)
    cache <- readRDS(file.path(report_dir, "session_objects.rds"))
    expect_is(cache$raster, "PackedSpatRaster")
    # load chunk after the first chunk
    expect_equal(result[4:6], c("```{r}", "#| include: false", "cache <- readRDS('session_objects.rds')"))
    # only the chunk creating the raster is not evaluated
    expect_equal(sum(result == "#| eval: false"), 1)
    expect_equal(result[which(result == "#| eval: false") + 1], "raster <- select_user('bio05.tif')")
  })
}
