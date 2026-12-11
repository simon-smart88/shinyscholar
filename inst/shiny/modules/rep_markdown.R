rep_markdown_module_ui <- function(id) {
  ns <- shiny::NS(id)
  tagList(
    selectInput(ns("file_type"), label = "Select download file type",
                choices = c("Quarto" = ".qmd", "HTML" = ".html")),
    downloadButton(ns("download"), "Download session code")
  )
}

rep_markdown_module_server <- function(id, common, parent_session, map, COMPONENT_MODULES) {
  moduleServer(id, function(input, output, session) {

    output$download <- downloadHandler(
      filename = function() {
        paste0("shinyscholar-session-", Sys.Date(), input$file_type)
      },
      content = function(file) {
        # components in the order they appear in the app, with rep first so
        # that the environment is restored before running the analysis
        components <- names(COMPONENT_MODULES)
        components <- c("rep", components[components != "rep"])

        module_qmd <- function(module) {
          qmd_vars <- list()
          if (!is.null(module$qmd_function)) {
            qmd_vars <- do.call(module$qmd_function, list(common))
          }
          knit_params <- c(file = module$qmd_file, lapply(qmd_vars, printVecAsis))
          c(do.call(knitr::knit_expand, knit_params), "")
        }

        # each component is a tab containing the modules that have been used
        # and have a qmd
        component_qmds <- lapply(components, function(component) {
          used <- Filter(function(module) {
            module$id %in% names(common$meta) && !is.null(module$qmd_file)
          }, COMPONENT_MODULES[[component]])
          if (length(used) == 0) return(NULL)
          c(paste("##", used[[1]]$long_component), "", unlist(lapply(used, module_qmd)))
        })

        # the intro opens the tabset, which is closed at the end
        intro_qmd <- knitr::knit_expand("Rmd/userReport_intro.qmd", date = Sys.Date())
        # collapse before splitting so that blank lines are kept, as headings
        # must be preceded by a blank line
        qmd <- c(intro_qmd, "", unlist(component_qmds), ":::")
        qmd <- strsplit(paste(qmd, collapse = "\n"), "\n")[[1]]

        # split very long lines e.g. from large vectors as R can't run them
        long_lines <- which(nchar(qmd) > 4000)
        for (l in rev(long_lines)) {
          qmd <- append(qmd[-l], strwrap(qmd[l], 4000), l - 1)
        }

        # render in a separate directory as quarto creates files alongside the input
        report_dir <- tempfile(pattern = "report_")
        dir.create(report_dir)
        on.exit(unlink(report_dir, recursive = TRUE), add = TRUE)
        session_file <- file.path(report_dir, "session.qmd")
        writeLines(qmd, session_file, useBytes = TRUE)

        if (input$file_type == ".qmd") {
          file.copy(session_file, file, overwrite = TRUE)
        } else {
          # show the code without running it
          quarto::quarto_render(session_file, output_format = "html", execute = FALSE, quiet = TRUE)
          file.copy(file.path(report_dir, "session.html"), file, overwrite = TRUE)
        }
      }
    )

  }
)}
