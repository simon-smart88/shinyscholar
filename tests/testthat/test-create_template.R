modules <- data.frame(
  "component" = c("select", "select", "plot", "plot"),
  "long_component" = c("Select data", "Select data", "Plot data", "Plot data"),
  "module" = c("user", "query", "hist", "scatter"),
  "long_module" = c("Upload your own data", "Query a database to obtain data",
                    "Plot the data as a histogram", "Plot the data as a scatterplot"),
  "map" = c(TRUE, FALSE, FALSE, FALSE),
  "result" = c(TRUE, FALSE, FALSE, FALSE),
  "qmd" = c(TRUE, TRUE, TRUE, TRUE),
  "save" = c(TRUE, TRUE, TRUE, TRUE),
  "download" = c(FALSE, FALSE, TRUE, TRUE),
  "async" = c(TRUE, FALSE, FALSE, FALSE))

common_objects = c("raster", "histogram", "scatter")

test_that("Check create template returns expected errors", {

  directory <- tempfile()
  dir.create(directory, recursive = TRUE)
  dir.create(file.path(directory, "existing"))

  expect_error(create_template(path = 123, name = "shinyscholara",
               common_objects = common_objects, modules = modules,
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "path must be a character string")

  expect_error(create_template(path = "~/a_faulty_path", name = "shinyscholara",
               common_objects = common_objects, modules = modules,
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "The specified path does not exist")

  expect_error(create_template(path = "~", name = 123,
               common_objects = common_objects, modules = modules,
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "name must be a character string")

  expect_error(create_template(path = "~", name = "shiny_scholar",
              common_objects = common_objects, modules = modules,
              author = "Simon E. H. Smart", install = FALSE, logger = NULL),
              "Package names can only contain letters and numbers")

  expect_error(create_template(path = "~", name = "1shinyscholar",
               common_objects = common_objects, modules = modules,
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "Package names cannot start with numbers")

  expect_error(create_template(path = "~", name = "shiny",
               common_objects = common_objects, modules = modules,
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "A package on CRAN already uses that name")

  expect_error(create_template(path = directory, name = "existing",
               common_objects = common_objects, modules = modules,
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "The specified app directory already exists")

  expect_error(create_template(path = directory, name = "shinydemo",
               common_objects = common_objects, modules = modules, cached_objects = 1,
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "cached_objects must be a vector of character strings")

  expect_error(create_template(path = directory, name = "shinydemo",
               common_objects = common_objects, modules = modules,
               cached_objects = c("raster", "model", "data"),
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "cached_objects contains model,data which are not in common_objects")

  expect_error(create_template(path = directory, name = "shinydemo",
                 common_objects = common_objects, modules = "not_df",
                 author = "Simon E. H. Smart", install = FALSE, logger = NULL),
                 "modules must be a dataframe")

  expect_warning(create_template(path = directory, name = "shinydemo",
               common_objects = common_objects, modules = within(modules, rm("async")),
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "As of v0.2.0 the modules dataframe should also contain an async column")

  rmd_directory <- tempfile()
  dir.create(rmd_directory)
  rmd_modules <- modules
  colnames(rmd_modules)[colnames(rmd_modules) == "qmd"] <- "rmd"
  expect_warning(create_template(path = rmd_directory, name = "shinydemo",
               common_objects = common_objects, modules = rmd_modules,
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "As of v0.5.0 the rmd column of the modules dataframe has been renamed to qmd")
  module_dir <- file.path(rmd_directory, "shinydemo", "inst", "shiny", "modules")
  expect_true(file.exists(file.path(module_dir, "plot_hist.qmd")))

  expect_warning(create_module("plot_extra", file.path(rmd_directory, "shinydemo"), rmd = TRUE),
                 "As of v0.5.0 the rmd argument has been renamed to qmd")
  expect_true(file.exists(file.path(module_dir, "plot_extra.qmd")))
  expect_true(any(grepl("plot_extra_module_qmd", readLines(file.path(module_dir, "plot_extra.R")))))

  expect_error(create_template(path = "~", name = "shinydemo",
               common_objects = common_objects, modules = within(modules, rm("long_module")),
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
                 "The modules dataframe must contain the column\\(s\\): long_module")

  expect_error(create_template(path = "~", name = "shinydemo",
               common_objects = common_objects, modules = within(modules, rm("long_module", "map")),
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
                 "The modules dataframe must contain the column\\(s\\): long_module,map")

  expect_error(create_template(path = "~", name = "shinydemo",
               common_objects = common_objects,
               modules = cbind(modules, data.frame("banana" = rep(FALSE, 4))),
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "The modules dataframe contains banana which is/are not valid column names")

  expect_error(create_template(path = "~", name = "shinydemo",
               common_objects = common_objects,
               modules = cbind(modules, data.frame("banana" = rep(FALSE, 4), "apple" = rep(1,4))),
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "The modules dataframe contains banana,apple which is/are not valid column names")

  modules$map <- c(FALSE, FALSE, FALSE, FALSE)
  expect_error(create_template(path = "~", name = "shinydemo",
               common_objects = common_objects, modules = modules,
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "You have included a map but none of your modules use it")

  modules$map <- c(TRUE, TRUE, FALSE, FALSE)
  modules$result <- c(FALSE, FALSE, FALSE, FALSE)
  expect_error(create_template(path = "~", name = "shinydemo",
               common_objects = common_objects, modules = modules,
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "At least one module must return results")

  modules$result <- c(FALSE, FALSE, TRUE, TRUE)
  expect_error(create_template(path = "~", name = "shinydemo",
               common_objects = modules, modules = modules,
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "common_objects must be a vector of character strings")

  expect_error(create_template(path = "~", name = "shinydemo",
               common_objects = c(123, 123), modules = modules,
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               "common_objects must be a vector of character strings")

  expect_error(create_template(path = "~", name = "shinydemo",
               common_objects = c("logger", common_objects), modules = modules,
               author = "Simon E. H. Smart", install = FALSE, logger = NULL),
               paste0("common_objects contains logger which are included\nin common by default\\. ",
                      "Please choose a different name\\."))

  expect_error(create_template(path = "~", name = "shinydemo",
               common_objects = common_objects, modules = modules,
               author = 123, install = FALSE, include_map = "no", logger = NULL),
               "author must be a character string")

  expect_error(create_template(path = "~", name = "shinydemo",
               common_objects = common_objects, modules = modules,
               author = "Simon E. H. Smart", install = FALSE, include_map = "no", logger = NULL),
               "include_map, include_table")

})

test_that("Check create template function works as expected", {

  withr::local_envvar(
    R_USER_CACHE_DIR = tempfile(),
  )

  withr::with_temp_libpaths({
    modules$map <- c(TRUE, TRUE, FALSE, FALSE)

    directory <- tempfile()
    dir.create(directory, recursive = TRUE)

    name <- "shinyscholara"

    create_template(path = directory, name = name,
         common_objects = common_objects, modules = modules,
         cached_objects = c("raster", "histogram"),
         author = "Simon E. H. Smart", install = FALSE)

    expect_true(file.exists(file.path(directory, name, "inst", "shiny", "server.R")))
    expect_true(file.exists(file.path(directory, name, "inst", "shiny", "ui.R")))
    expect_true(file.exists(file.path(directory, name, "inst", "shiny", "global.R")))
    expect_true(file.exists(file.path(directory, name, "R", "select_user_f.R")))
    expect_true(file.exists(file.path(directory, name, "R", paste0("run_", name, ".R"))))
    expect_true(file.exists(file.path(directory, name, "inst", "shiny", "modules", "select_user.R")))
    expect_true(file.exists(file.path(directory, name, "inst", "shiny", "modules", "select_user.qmd")))
    expect_true(file.exists(file.path(directory, name, "inst", "shiny", "modules", "select_user.yml")))
    expect_true(file.exists(file.path(directory, name, "inst", "shiny", "modules", "select_user.md")))
    expect_true(file.exists(file.path(directory, name, "tests", "testthat", "helper_module_server.R")))
    expect_true(file.exists(file.path(directory, name, "tests", "testthat", "test-select_user.R")))

    quarto_lines <- readLines(file.path(directory, name, "inst", "shiny", "modules", "rep_quarto.R"))
    expect_true(any(grepl('cached_objects <- c("raster", "histogram")', quarto_lines, fixed = TRUE)))
    expect_false(any(grepl("SpatRaster", quarto_lines)))

    if (suggests){
      devtools::document(file.path(directory, name))
      pak::local_install(file.path(directory, name), dependencies = FALSE)

      app <- shinytest2::AppDriver$new(app_dir = file.path(directory, name, "inst", "shiny"), name = "create_test")
      common <- app$get_value(export = "common")
      expect_true(is.null(common$raster))
      app$stop()
    }
  })
})

test_that("Check create template function works with false settings", {

  withr::local_envvar(
    R_USER_CACHE_DIR = tempfile(),
  )

  withr::with_temp_libpaths({
    modules$map <- c(FALSE, FALSE, FALSE, FALSE)
    modules$result <- c(TRUE, FALSE, FALSE, FALSE)
    modules$qmd = c(FALSE, FALSE, FALSE, FALSE)
    modules$save = c(FALSE, FALSE, FALSE, FALSE)
    modules$download = c(FALSE, FALSE, FALSE, FALSE)
    modules$async = c(FALSE, FALSE, FALSE, FALSE)

    directory <- tempfile()
    dir.create(directory, recursive = TRUE)
    name <- "shinyscholarb"

    create_template(path = directory, name = name,
                    common_objects = common_objects, modules = modules,
                    author = "Simon E. H. Smart", include_map = FALSE,
                    include_table = FALSE, include_code = FALSE, install = FALSE)

    expect_true(file.exists(file.path(directory, name, "inst", "shiny", "server.R")))
    expect_true(file.exists(file.path(directory, name, "inst", "shiny", "ui.R")))
    expect_true(file.exists(file.path(directory, name, "inst", "shiny", "global.R")))
    expect_true(file.exists(file.path(directory, name, "R", "select_user_f.R")))
    expect_true(file.exists(file.path(directory, name, "R", paste0("run_", name, ".R"))))
    expect_true(file.exists(file.path(directory, name, "inst", "shiny", "modules", "select_user.R")))
    expect_true(file.exists(file.path(directory, name, "inst", "shiny", "modules", "select_user.yml")))
    expect_true(file.exists(file.path(directory, name, "inst", "shiny", "modules", "select_user.md")))
    expect_false(file.exists(file.path(directory, name, "inst", "shiny", "modules", "select_user.qmd")))
    expect_false(file.exists(file.path(directory, name, "inst", "shiny", "modules", "core_mapping.R")))
    expect_false(file.exists(file.path(directory, name, "inst", "shiny", "modules", "core_code.R")))
    expect_false(file.exists(file.path(directory, name, "inst", "shiny", "modules", "core_analytics.R")))
    expect_false(file.exists(file.path(directory, name, "inst", "shiny", "www", "js", "google_analytics.js")))
    expect_false(any(grepl("GOOGLE_ANALYTICS_ID", readLines(file.path(directory, name, "inst", "shiny", "global.R")))))

    # the caching code is included so that objects can be added later
    quarto_lines <- readLines(file.path(directory, name, "inst", "shiny", "modules", "rep_quarto.R"))
    expect_true(any(grepl("cached_objects <- c()", quarto_lines, fixed = TRUE)))
    expect_true(any(grepl("cache_report_objects <- function", quarto_lines, fixed = TRUE)))

    if (suggests){
      devtools::document(file.path(directory, name))
      pak::local_install(file.path(directory, name), dependencies = FALSE)

      app <- shinytest2::AppDriver$new(app_dir = file.path(directory, name, "inst", "shiny"), name = "create_test")
      common <- app$get_value(export = "common")
      expect_true(is.null(common$raster))
      app$stop()
    }
  })
})

test_that("Check create template includes analytics", {

  withr::local_envvar(
    R_USER_CACHE_DIR = tempfile(),
  )

  withr::with_temp_libpaths({
    modules$map <- c(TRUE, TRUE, FALSE, FALSE)

    directory <- tempfile()
    dir.create(directory, recursive = TRUE)
    name <- "shinyscholarf"
    app_path <- file.path(directory, name)

    create_template(path = directory, name = name,
                    common_objects = common_objects, modules = modules,
                    author = "Simon E. H. Smart", analytics = TRUE, install = FALSE)

    expect_true(file.exists(file.path(app_path, "inst", "shiny", "modules", "core_analytics.R")))
    for (js in c("cookies.js", "google_analytics.js", "js.cookie.min.js")){
      expect_true(file.exists(file.path(app_path, "inst", "shiny", "www", "js", js)))
    }
    global_file <- file.path(app_path, "inst", "shiny", "global.R")
    global_lines <- readLines(global_file)
    expect_true(any(grepl('GOOGLE_ANALYTICS_ID <- ""', global_lines, fixed = TRUE)))
    expect_true(any(grepl("core_analytics_module_ui", readLines(file.path(app_path, "inst", "shiny", "ui.R")))))
    expect_true(any(grepl("core_analytics_module_server", readLines(file.path(app_path, "inst", "shiny", "server.R")))))
    analytics_lines <- readLines(file.path(app_path, "inst", "shiny", "modules", "core_analytics.R"))
    expect_true(any(grepl(paste0('package = "', name, '"'), analytics_lines, fixed = TRUE)))
    expect_false(any(grepl("\\{\\{|\\}\\}", analytics_lines)))

    if (suggests){
      devtools::document(app_path)
      pak::local_install(app_path, dependencies = FALSE)

      # a warning is shown until the measurement ID is set
      app <- shinytest2::AppDriver$new(app_dir = file.path(app_path, "inst", "shiny"), name = "create_analytics")
      logger <- app$get_value(export = "logger")
      expect_true(grepl("GOOGLE_ANALYTICS_ID has not been set", logger))
      app$stop()

      # once the ID is set, users are asked for consent and if they accept, a
      # cookie stores their response and the analytics script is loaded
      writeLines(sub('GOOGLE_ANALYTICS_ID <- ""', 'GOOGLE_ANALYTICS_ID <- "G-TEST"', global_lines, fixed = TRUE), global_file)
      app <- shinytest2::AppDriver$new(app_dir = file.path(app_path, "inst", "shiny"), name = "create_analytics")
      logger <- app$get_value(export = "logger")
      expect_false(grepl("GOOGLE_ANALYTICS_ID", logger))
      expect_match(app$get_text(".swal-title, .sweet-alert h2"), "Data protection notice")
      expect_false(app$get_js("typeof gtag === 'function'"))
      app$set_inputs("core_analytics-cookie_accept" = TRUE, allow_no_input_binding_ = TRUE)
      expect_equal(app$get_js("Cookies.get('accept_analytics')"), "true")
      expect_true(app$get_js("typeof gtag === 'function'"))
      app$stop()

      # the response is remembered
      app <- shinytest2::AppDriver$new(app_dir = file.path(app_path, "inst", "shiny"), name = "create_analytics")
      expect_true(app$get_js("typeof gtag === 'function'"))
      app$stop()
    }
  })
})

test_that("Check async, no map runs correctly", {
  if (suggests){

    withr::local_envvar(
      R_USER_CACHE_DIR = tempfile(),
    )

    withr::with_temp_libpaths({
      modules$map <- c(FALSE, FALSE, FALSE, FALSE)
      modules$result <- c(TRUE, FALSE, FALSE, FALSE)
      modules$qmd = c(FALSE, FALSE, FALSE, FALSE)
      modules$save = c(FALSE, FALSE, FALSE, FALSE)
      modules$download = c(FALSE, FALSE, TRUE, TRUE)
      modules$async = c(TRUE, FALSE, FALSE, FALSE)

      directory <- tempfile()
      dir.create(directory, recursive = TRUE)
      name <- "shinyscholarc"

      create_template(path = directory, name = name,
                  common_objects = common_objects, modules = modules,
                  author = "Simon E. H. Smart", include_map = FALSE,
                  include_table = FALSE, include_code = FALSE, install = FALSE)

      devtools::document(file.path(directory, name))
      pak::local_install(file.path(directory, name), dependencies = FALSE)

      app <- shinytest2::AppDriver$new(app_dir = file.path(directory, name, "inst", "shiny"), name = "create_test")
      common <- app$get_value(export = "common")
      expect_true(is.null(common$raster))
      app$stop()
    })
  }
})

test_that("Check async, with map runs correctly", {
  if (suggests){

    withr::local_envvar(
      R_USER_CACHE_DIR = tempfile(),
    )

    withr::with_temp_libpaths({
      modules$map <- c(TRUE, FALSE, FALSE, FALSE)
      modules$result <- c(TRUE, FALSE, FALSE, FALSE)
      modules$qmd = c(FALSE, FALSE, FALSE, FALSE)
      modules$save = c(FALSE, FALSE, FALSE, FALSE)
      modules$download = c(FALSE, FALSE, TRUE, TRUE)
      modules$async = c(TRUE, FALSE, FALSE, FALSE)

      directory <- tempfile()
      dir.create(directory, recursive = TRUE)
      name <- "shinyscholard"

      create_template(path = directory, name = name,
                      common_objects = common_objects, modules = modules,
                      author = "Simon E. H. Smart", include_map = TRUE,
                      include_table = FALSE, include_code = TRUE, install = FALSE)

      devtools::document(file.path(directory, name))
      pak::local_install(file.path(directory, name), dependencies = FALSE)

      app <- shinytest2::AppDriver$new(app_dir = file.path(directory, name, "inst", "shiny"), name = "create_test")
      common <- app$get_value(export = "common")
      expect_true(is.null(common$raster))
      app$stop()
    })
  }
})


test_that("Check a template matching the example app can produce a report", {
  skip_if_not(suggests)
  skip_if_not(quarto::quarto_available())
  skip_if(is_fedora())
  skip_on_cran()

  withr::local_envvar(
    R_USER_CACHE_DIR = tempfile(),
  )

  withr::with_temp_libpaths({
    example_modules <- data.frame(
      "component" = c("select", "select", "select", "plot", "plot", "plot", "plot"),
      "long_component" = c(rep("Select data", 3), rep("Plot data", 4)),
      "module" = c("query", "async", "user", "hist", "scatter", "auto", "semi"),
      "long_module" = c("Obtain vegetation cover data through an API",
                        "Obtain vegetation cover data through an API asynchronously",
                        "Upload your own raster data",
                        "Plot data on a histogram",
                        "Plot data on a scatterplot",
                        "Plot data on a histogram automatically",
                        "Plot data on a histogram semi-automatically"),
      "map" = c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE),
      "result" = c(FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, TRUE),
      "qmd" = rep(TRUE, 7),
      "save" = rep(TRUE, 7),
      "download" = c(FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, TRUE),
      "async" = c(FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE))

    directory <- tempfile()
    dir.create(directory, recursive = TRUE)
    name <- "shinyscholare"
    app_path <- file.path(directory, name)

    create_template(path = directory, name = name,
                    common_objects = c("raster", "histogram", "histogram_auto",
                                       "histogram_semi", "scatterplot"),
                    modules = example_modules, cached_objects = "raster",
                    author = "Simon E. H. Smart", include_map = TRUE,
                    include_table = TRUE, include_code = TRUE, install = FALSE)

    # replace the generated modules and functions with those of the example app
    module_ids <- paste(example_modules$component, example_modules$module, sep = "_")
    module_files <- unlist(lapply(module_ids, function(id) {
      system.file("shiny", "modules", paste0(id, c(".R", ".yml", ".md", ".qmd")), package = "shinyscholar")
    }))
    expect_true(all(file.copy(module_files, file.path(app_path, "inst", "shiny", "modules"), overwrite = TRUE)))

    function_files <- list.files(test_path("..", "..", "R"), pattern = "_f\\.R$", full.names = TRUE)
    if (length(function_files) == 0) {
      skip("The package source R directory is not available")
    }
    unlink(list.files(file.path(app_path, "R"), pattern = "_f\\.R$", full.names = TRUE))
    # the functions check shinyscholar's Suggests, which don't exist in a new app
    for (function_file in function_files) {
      function_lines <- readLines(function_file)
      function_lines <- function_lines[!grepl("^\\s*check_suggests\\(\\)$", function_lines)]
      function_lines <- sub("check_suggests(example = TRUE)", "TRUE", function_lines, fixed = TRUE)
      writeLines(function_lines, file.path(app_path, "R", basename(function_file)))
    }

    # SpatRasters must be converted before they can be cached, which app
    # developers need to add, so copy the lines from the example app
    example_lines <- readLines(system.file("shiny", "modules", "rep_quarto.R", package = "shinyscholar"))
    quarto_file <- file.path(app_path, "inst", "shiny", "modules", "rep_quarto.R")
    quarto_lines <- readLines(quarto_file)
    quarto_lines <- append(quarto_lines, grep("terra::wrap", example_lines, value = TRUE),
                           grep("cache <- mget(", quarto_lines, fixed = TRUE))
    quarto_lines <- append(quarto_lines, grep("terra::unwrap", example_lines, value = TRUE),
                           grep("cache <- readRDS(", quarto_lines, fixed = TRUE))
    writeLines(quarto_lines, quarto_file)

    # the example modules use terra, which create_template removes from the report
    intro_file <- file.path(app_path, "inst", "shiny", "Rmd", "userReport_intro.qmd")
    intro_lines <- readLines(intro_file)
    writeLines(append(intro_lines, "library(terra)", grep("^```\\{r", intro_lines)[1]), intro_file)

    devtools::document(app_path)
    pak::local_install(app_path, dependencies = FALSE)

    # the report is rendered in a separate process which must also be able to
    # load the new app's package from the temporary library
    withr::local_envvar(R_LIBS = paste(.libPaths(), collapse = .Platform$path.sep))

    app <- shinytest2::AppDriver$new(app_dir = file.path(app_path, "inst", "shiny"), name = "create_example")
    app$set_inputs(tabs = "select")
    app$set_inputs(selectSel = "select_user")
    app$upload_file("select_user-raster" = raster_path)
    app$set_inputs("select_user-name" = "bio")
    app$click("select_user-run")
    app$set_inputs(tabs = "plot")
    app$set_inputs(plotSel = "plot_scatter")
    app$click("plot_scatter-run")
    app$set_inputs(tabs = "rep")
    app$set_inputs(repSel = "rep_quarto")

    app$set_inputs("rep_quarto-file_type" = ".qmd")
    app$click("rep_quarto-download")
    app$wait_for_value(input = "rep_quarto-complete")
    lines <- readLines(app$get_download("rep_quarto-dl_report"))
    # library chunk, two select_user chunks and plot_scatter
    expect_equal(sum(grepl("^```\\{r", lines)), 4)
    expect_true(any(grepl(paste0("library(", name, ")"), lines, fixed = TRUE)))
    expect_true(any(grepl("plot_scatter(raster, ", lines, fixed = TRUE)))
    expect_equal(grep("^## ", lines, value = TRUE),
                 c("## Introduction", "## Select data", "## Plot data"))

    # html report with outputs, which uses the cached raster
    app$set_inputs("rep_quarto-file_type" = ".html")
    app$set_inputs("rep_quarto-render" = TRUE)
    previous <- app$get_value(input = "rep_quarto-complete")
    app$click("rep_quarto-download")
    app$wait_for_value(input = "rep_quarto-complete", ignore = list(previous), timeout = 120000)
    html <- paste(readLines(app$get_download("rep_quarto-dl_report"), warn = FALSE), collapse = "\n")
    expect_match(html, "cell-output")
    expect_match(html, "plot_scatter")
    app$stop()
  })
})

test_that("{testServer}: code tab of a new app handles modules without a function", {
  skip_if_not(suggests)

  directory <- tempfile()
  dir.create(directory)
  modules$map <- FALSE
  create_template(path = directory, name = "shinydemo",
                  common_objects = common_objects, modules = modules,
                  author = "Simon E. H. Smart", include_map = FALSE, install = FALSE)

  withr::local_package("shiny")
  env <- new.env()
  source(file.path(directory, "shinydemo", "inst", "shiny", "modules", "core_code.R"), local = env)
  # the new app is not installed so look up the functions in this package
  env$getFromNamespace <- function(x, ns) utils::getFromNamespace(x, "shinyscholar")
  local_mocked_bindings(updateAceEditor = function(session, editorId, value) code <<- value,
                        .package = "shinyAce")

  expected <- c(rep_quarto = "There is no function for this module", plot_hist = "^plot_hist <- function")
  for (module in names(expected)) {
    code <- ""
    shiny::testServer(env$core_code_module_server, args = list(common = list(), module = module), {
      session$setInputs(code_choice = "Function")
    })
    expect_match(code, expected[[module]])
  }
})
