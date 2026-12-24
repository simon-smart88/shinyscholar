# Helpers for testing individual modules with shiny::testServer() rather than
# spinning up the whole app with shinytest2.
#
# Usage:
#   common <- test_common(raster = raster)
#   shiny::testServer(module_server("plot_hist"), args = list(common = common), {
#     session$setInputs(bins = 20, pal = "Greens", run = 1)
#     expect_is(common$histogram, "function")
#   })
#
# Inside the testServer expression `input`, `output` and `session` refer to the
# module, `common` is the object passed in and the module's save/load list is
# available via `session$returned`. Note that JavaScript is not run, so
# behaviour that relies on it (e.g. shinyjs) cannot be tested this way.

app_dir <- system.file("shiny", package = "shinyscholar")

# Environment containing the packages and helper functions that modules expect
# to be available when they run inside the app (see global.R)
module_parent_env <- local({
  env <- new.env(parent = asNamespace("shinyscholar"))
  for (pkg in c("shiny", "bslib", "gargoyle", "glue", "leaflet")) {
    if (!requireNamespace(pkg, quietly = TRUE)) next
    for (fn in getNamespaceExports(pkg)) {
      if (!exists(fn, envir = env, inherits = FALSE)) {
        assign(fn, getExportedValue(pkg, fn), envir = env)
      }
    }
  }
  sys.source(file.path(app_dir, "ui_helpers.R"), envir = env)
  env
})

# All the gargoyle triggers that are initialised in server.R
module_trigger_names <- function() {
  ids <- tools::file_path_sans_ext(
    list.files(file.path(app_dir, "modules"), pattern = "\\.yml$")
  )
  c("intro", "clear_map", ids)
}

#' Create a fresh common object, as created in global.R and server.R
#' @param ... Fields of common to populate e.g. `raster = raster`
test_common <- function(...) {
  env <- new.env()
  sys.source(file.path(app_dir, "common.R"), envir = env)
  common <- env$common_class$new()
  common$logger <- shiny::reactiveVal("")
  fields <- list(...)
  for (field in names(fields)) {
    common[[field]] <- fields[[field]]
  }
  common
}

#' After every flush (e.g. each `session$setInputs()`), wait for any running
#' asynchronous tasks in `common$tasks` to complete and flush again so that the
#' observers handling their results have run. This means tests of asynchronous
#' modules can be written in the same way as synchronous ones.
#' @param common The common object passed to the module
#' @param session The MockShinySession created by testServer()
#' @param timeout Maximum number of seconds to wait for tasks to complete
wait_for_tasks <- function(common, session, timeout = 300) {
  waiting <- FALSE
  session$onFlushed(function() {
    if (waiting) return()
    waiting <<- TRUE
    on.exit(waiting <<- FALSE)
    running <- function() {
      # only real tasks complete, so ignore any test doubles
      tasks <- Filter(function(task) inherits(task, "ExtendedTask"), common$tasks)
      any(vapply(tasks, function(task) {
        shiny::isolate(task$status()) == "running"
      }, logical(1)))
    }
    if (!running()) return()
    start <- Sys.time()
    while (running()) {
      if (difftime(Sys.time(), start, units = "secs") > timeout) {
        stop("Asynchronous task did not complete within ", timeout, " seconds")
      }
      later::run_now(0.1)
      session$flushReact()
    }
    # the task may complete during the final flush so flush once more to make
    # sure the observer handling the result has run
    session$flushReact()
  }, once = FALSE)
}

#' Load a module's code and return a server function suitable for testServer()
#' @param id The module id e.g. `plot_hist`
module_server <- function(id) {
  env <- new.env(parent = module_parent_env)
  sys.source(file.path(app_dir, "modules", paste0(id, ".R")), envir = env)
  server <- get(paste0(id, "_module_server"), envir = env)

  function(id, common, parent_session = shiny::MockShinySession$new(), map = NULL, ...) {
    # replicate the trigger initialisation done in server.R
    do.call(gargoyle::init, as.list(module_trigger_names()))
    wait_for_tasks(common, shiny::getDefaultReactiveDomain())
    args <- list(id, common = common, parent_session = parent_session, ...)
    # only modules that use the map take it as an argument
    if ("map" %in% names(formals(server))) {
      args["map"] <- list(map)
    }
    do.call(server, args)
  }
}

