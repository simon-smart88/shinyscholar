#' @title Register a shinyscholar module
#' @description Currently disabled as cannot be used with apps created by shinyscholar.
#' Before running the shinyscholar application with
#' \code{run_shinyscholar()}, you can register your own modules to be used in
#' shinyscholar.
#' @param config_file The path to a YAML file that contains the information about
#' one or more modules.
#' @returns No return value, called for side effects
#' @seealso \code{\link[shinyscholar]{create_module}}
#' @export
register_module <- function(config_file) {

  stop("This function is not yet developed for use with apps created by shinyscholar")

  full_path <- NULL
  tryCatch({
    full_path <- normalizePath(path = config_file, mustWork = TRUE)
  }, error = function(e) {})

  if (is.null(full_path)) {
    stop("Cannot find the given file: ", config_file, call. = FALSE)
  }
  if (tools::file_ext(full_path) != "yml") {
    stop("The provided file is not a YAML file: ", config_file, call. = FALSE)
  }

  new_paths <- unique(c(getOption("shinyscholar_module_configs"), full_path))
  options("shinyscholar_module_configs" = new_paths)
}

#' @title Create a shinyscholar module
#' @description Create the template of a new shinyscholar module.
#' @param id character. The id of the module.
#' @param dir character. Path to the parent directory containing the application
#' @param map logical. Whether or not the module should support modifying the map.
#' @param result logical. Whether or not the module should support showing information in
#' the Result tab.
#' @param qmd logical. Whether or not the module should add Quarto code to the
#' reproducible report.
#' @param save logical. Whether or not the module has some custom data to save when the
#' user saves the current session.
#' @param download logical. Whether or not the module should add code to handle downloading
#' a file.
#' @param async logical. Whether or not the module will operate asynchronously.
#' @param init logical. Whether or not the function is being used inside of the init function
#' @param rmd Deprecated. Use `qmd` instead.
#' @returns No return value, called for side effects
#' @seealso \code{\link[shinyscholar]{register_module}}
#' @export
create_module <- function(id, dir, map = FALSE, result = FALSE, qmd = FALSE, save = FALSE, download = FALSE, async = FALSE, init = FALSE, rmd = NULL) {
  if (!is.null(rmd)){
    warning("As of v0.5.0 the rmd argument has been renamed to qmd", call. = FALSE)
    qmd <- rmd
  }

  if (!grepl("^[A-Za-z0-9_]+$", id)) {
    stop("The id can only contain English characters, digits, and underscores",
         call. = FALSE)
  }

  if (file.exists(file.path(dir, glue::glue("{id}.R")))){
    stop("A module with that name already exists", call. = FALSE)
  }

  module_dir <- file.path(dir, "inst", "shiny", "modules")

  if (!dir.exists(module_dir)){
    stop("No modules could be found in the specified folder")
  }

  # only create the yml and edit global.R when not created with init() which otherwise creates them
  if (!init){
    yml_path <- file.path(module_dir, glue::glue("{id}.yml"))
    file.copy(system.file("module_skeleton", "skeleton.yml", package = "shinyscholar"),
              yml_path, overwrite = TRUE)
    yml <- readLines(yml_path)
    component <- strsplit(id, "_")[[1]][1]
    module <- strsplit(id, "_")[[1]][2]
    yml[1] <- glue::glue('component: "{component}"')
    writeLines(yml, yml_path)

    global_lines <- readLines(file.path(dir, "inst", "shiny", "global.R"))
    component_line <- global_lines[grep("COMPONENTS <- *", global_lines)]
    # component names are the names of the COMPONENTS vector
    existing_components <- regmatches(component_line, gregexpr("[A-Za-z0-9_]+(?=\\s*=)", component_line, perl = TRUE))[[1]]

    if (component %in% existing_components){
      last_module_line <- glue::glue("*modules/{component}*")
      insert_line <- max(grep(last_module_line, global_lines)) + 1
      global_lines <- append(global_lines, glue::glue('  "modules/{id}.yml",'), insert_line)
      writeLines(global_lines, file.path(dir, "inst", "shiny", "global.R"))
    } else {
      warning("The new module belongs to a new component - some changes need to be made manually.
              See 'Adding extra components' in the README")
    }

  }

  file.copy(system.file("module_skeleton", "skeleton.md", package = "shinyscholar"),
            file.path(module_dir, glue::glue("{id}.md")), overwrite = TRUE)

  if (qmd) {
    file.copy(system.file("module_skeleton", "skeleton.qmd", package = "shinyscholar"),
              file.path(module_dir, glue::glue("{id}.qmd")), overwrite = TRUE)
  }

  # create the main module file with the custom options
  if (!async){
    r_file <- system.file("module_skeleton", "skeletonR.Rmd", package = "shinyscholar")
  } else {
    r_file <- system.file("module_skeleton", "skeleton_asyncR.Rmd", package = "shinyscholar")
  }

  module_params <- c(file = r_file,
                     list(id = id,
                          map = map,
                          result = result,
                          qmd = qmd,
                          save = save,
                          download = download))
  module_lines <- tidy_purl(module_params)
  writeLines(module_lines, file.path(module_dir, glue::glue("{id}.R")))

  # create empty function
  function_params <- c(
    file = system.file("module_skeleton", "function.Rmd", package = "shinyscholar"),
    list(id = id,
         async = async)
  )

  function_lines <- tidy_purl(function_params)
  writeLines(function_lines, file.path(dir, "R", paste0(id, "_f.R")))

  # create test
  desc <- readLines(file.path(dir, "DESCRIPTION"))
  app_library <- sub("Package: ", "", desc[1])
  common <- readLines(file.path(dir, "inst", "shiny", "common.R"))
  common_object <- sub("\\s*(\\w+)\\s*=.*", "\\1", common[5])

  test_params <- c(
    file = system.file("app_skeleton", "test.Rmd", package = "shinyscholar"),
    list(app_library = app_library,
         component = sub("_.*", "", id),
         module = id,
         common_object = common_object,
         async = async)
  )

  test_lines <- tidy_purl(test_params)
  writeLines(test_lines, file.path(dir, "tests", "testthat", paste0("test-", id, ".R")))

  # create the helpers used by the tests if they don't exist e.g. in apps
  # created with older versions
  helper_path <- file.path(dir, "tests", "testthat", "helper_module_server.R")
  if (!file.exists(helper_path)){
    helper_params <- c(
      file = system.file("app_skeleton", "helper_module_server.Rmd", package = "shinyscholar"),
      list(app_library = app_library)
    )
    writeLines(tidy_purl(helper_params), helper_path)
  }

  if (!init){
    # add map to async apps that contain a map
    async_app <- grepl("tasks", paste(common, collapse = ""))
    map_app <- file.exists(file.path(dir, "inst", "shiny", "modules", "core_mapping.R"))
    # the async skeleton already has a map argument
    if (async_app && map_app && !map && !async){
      module_lines <- gsub("id, common, parent_session", "id, common, parent_session, map", module_lines)
      writeLines(module_lines, file.path(module_dir, glue::glue("{id}.R")))
    }

  message(glue::glue("Template for module `{id}` successfully created at ",
                     "`{normalizePath(module_dir)}`."))
  }
  invisible()
}
