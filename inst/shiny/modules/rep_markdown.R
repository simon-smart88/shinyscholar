rep_markdown_module_ui <- function(id) {
  ns <- shiny::NS(id)
  tagList(
    selectInput(ns("file_type"), label = "Select download file type",
                choices = c("Quarto" = ".qmd", "HTML" = ".html")),
    conditionalPanel("input.file_type == '.html'",
                     bslib::input_switch(ns("render"), "Include outputs?", value = TRUE), ns = ns),
    bslib::input_task_button(ns("download"), "Download session code", icon = icon("download"), type = "default"),
    # the report is prepared asynchronously and then downloaded by clicking
    # this button, which is hidden using visibility so that it can be clicked
    div(style = "visibility: hidden;",
        downloadButton(ns("dl_report"), "")
    )
  )
}

rep_markdown_module_server <- function(id, common, parent_session, map, COMPONENT_MODULES) {
  moduleServer(id, function(input, output, session) {

    # Objects in common that are reused in the HTML report when outputs are
    # included instead of being recreated, e.g. data that was uploaded or slow
    # to create. Chunks that create these objects are shown but not run.
    cached_objects <- c("raster")

    # the directory containing the report and the file to download
    report_dir <- NULL
    report_file <- reactiveVal()

    # rendering can be slow if the code is run, so is done in a separate process
    render_task <- ExtendedTask$new(function(session_file, render_outputs) {
      mirai::mirai({
        quarto::quarto_render(session_file, output_format = "html",
                              execute = render_outputs, quiet = TRUE)
        sub("\\.qmd$", ".html", session_file)
      }, session_file = session_file, render_outputs = render_outputs)
    }) |> bslib::bind_task_button("download")

    observeEvent(input$download, {
      # objects from running tasks are incomplete so would be missing from the report
      status <- unlist(lapply(common$tasks, function(task) task$status()))
      if (any(status == "running")) {
        common$logger |> writeLog(type = "error", "Please wait for all analyses to finish before downloading the report")
        return()
      }

      render_outputs <- input$file_type == ".html" && isTRUE(input$render)

      # remove any previous report and render in a separate directory as quarto
      # creates files alongside the input
      if (!is.null(report_dir)) unlink(report_dir, recursive = TRUE)
      report_dir <<- tempfile(pattern = "report_")
      dir.create(report_dir)
      session_file <- file.path(report_dir, "session.qmd")

      qmd <- make_report_qmd(common, COMPONENT_MODULES, render_outputs)
      if (render_outputs) {
        qmd <- cache_report_objects(qmd, common, cached_objects, report_dir)
      }
      if (input$file_type == ".html" && !render_outputs) {
        # only fold the code when there are outputs to show
        qmd <- sub("code-fold: true", "code-fold: false", qmd, fixed = TRUE)
      }
      writeLines(qmd, session_file, useBytes = TRUE)

      if (input$file_type == ".qmd") {
        report_file(session_file)
        download_report()
      } else {
        show_loading_modal("Preparing the report")
        render_task$invoke(session_file, render_outputs)
      }
    })

    observeEvent(render_task$status(), {
      status <- render_task$status()
      if (status == "success") {
        report_file(render_task$result())
        close_loading_modal()
        download_report()
      }
      if (status == "error") {
        close_loading_modal()
        common$logger |> writeLog(type = "error", paste(
          "An error occurred trying to produce the report. Try downloading it without",
          "outputs or as a .qmd file and running the code to find the problem"))
      }
    })

    # click the hidden download button, or in testing set an input value to
    # show that the download is ready
    download_report <- function() {
      if (isTRUE(getOption("shiny.testmode"))) {
        shinyjs::runjs(glue::glue("Shiny.setInputValue('{session$ns('complete')}', '{Sys.time()}');"))
      } else {
        shinyjs::click("dl_report")
      }
    }

    output$dl_report <- downloadHandler(
      filename = function() {
        paste0("shinyscholar-session-", Sys.Date(), ".", tools::file_ext(report_file()))
      },
      content = function(file) {
        file.copy(report_file(), file, overwrite = TRUE)
      }
    )

    session$onSessionEnded(function() {
      if (!is.null(report_dir)) unlink(report_dir, recursive = TRUE)
    })

  }
)}

# Combine the introduction and the qmd of each module that has been used
make_report_qmd <- function(common, COMPONENT_MODULES, render_outputs) {
  # components in the order they appear in the app, with rep first so that the
  # environment is restored before running the analysis. rep is excluded when
  # running the code, as it would restore the environment
  components <- names(COMPONENT_MODULES)
  components <- components[components != "rep"]
  if (!render_outputs) {
    components <- c("rep", components)
  }

  module_qmd <- function(module) {
    qmd_vars <- list()
    if (!is.null(module$qmd_function)) {
      qmd_vars <- do.call(module$qmd_function, list(common))
    }
    knit_params <- c(file = module$qmd_file, lapply(qmd_vars, printVecAsis))
    c(do.call(knitr::knit_expand, knit_params), "")
  }

  # each component is a tab containing the modules that have been used and
  # have a qmd
  component_qmds <- lapply(components, function(component) {
    used <- Filter(function(module) {
      module$id %in% names(common$meta) && !is.null(module$qmd_file)
    }, COMPONENT_MODULES[[component]])
    if (length(used) == 0) return(NULL)
    c(paste("##", used[[1]]$long_component), "", unlist(lapply(used, module_qmd)))
  })

  # the intro opens the tabset, which is closed at the end
  intro_qmd <- knitr::knit_expand("Rmd/userReport_intro.qmd", date = Sys.Date())
  # collapse before splitting so that blank lines are kept, as headings must
  # be preceded by a blank line
  qmd <- c(intro_qmd, "", unlist(component_qmds), ":::")
  qmd <- strsplit(paste(qmd, collapse = "\n"), "\n")[[1]]

  # split very long lines e.g. from large vectors as R can't run them
  long_lines <- which(nchar(qmd) > 4000)
  for (l in rev(long_lines)) {
    qmd <- append(qmd[-l], strwrap(qmd[l], 4000), l - 1)
  }
  qmd
}

# Save the cached objects that exist in common to the report directory, add a
# hidden chunk after the first chunk to load them and stop the chunks that
# create them from running
cache_report_objects <- function(qmd, common, cached_objects, report_dir) {
  cached_objects <- Filter(function(object) !is.null(common[[object]]), cached_objects)
  if (length(cached_objects) == 0) return(qmd)

  cache <- mget(cached_objects, envir = common)
  # SpatRasters must be wrapped to be saved
  cache <- lapply(cache, function(x) if (inherits(x, "SpatRaster")) terra::wrap(x) else x)
  saveRDS(cache, file.path(report_dir, "session_objects.rds"))

  chunk_starts <- grep("^```\\{r", qmd)
  chunk_ends <- which(qmd == "```")
  assign_pattern <- paste0("^(", paste(cached_objects, collapse = "|"), ") <- ")
  creates_object <- vapply(chunk_starts, function(start) {
    end <- chunk_ends[chunk_ends > start][1]
    any(grepl(assign_pattern, qmd[start:end]))
  }, logical(1))

  load_chunk <- c("```{r}",
                  "#| include: false",
                  "cache <- readRDS('session_objects.rds')",
                  "cache <- lapply(cache, function(x) if (inherits(x, 'PackedSpatRaster')) terra::unwrap(x) else x)",
                  "list2env(cache, envir = environment())",
                  "```")
  first_chunk_end <- chunk_ends[chunk_ends > chunk_starts[1]][1]

  # insert from the end so that the earlier line numbers remain valid
  for (start in rev(chunk_starts[creates_object])) {
    qmd <- append(qmd, "#| eval: false", start)
  }
  append(qmd, load_chunk, first_chunk_end)
}
