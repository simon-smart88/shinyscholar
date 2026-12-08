rep_markdown_module_ui <- function(id) {
  ns <- shiny::NS(id)
  tagList(
    selectInput(ns("rmdFileType"), label = "Select download file type",
                choices = c("Rmd" = ".Rmd", "PDF" = ".pdf", "HTML" = ".html", "Word" = ".docx")),
    downloadButton(ns("download"), "Download session code")
  )
}

rep_markdown_module_server <- function(id, common, parent_session, map, COMPONENT_MODULES) {
  moduleServer(id, function(input, output, session) {

    output$download <- downloadHandler(
      filename = function() {
        paste0("shinyscholar-session-", Sys.Date(), input$rmdFileType)
      },
      content = function(file) {
        # modules in the order they appear in the app, with rep first so that
        # the environment is restored before running the analysis
        components <- names(COMPONENT_MODULES)
        components <- c("rep", components[components != "rep"])
        modules <- unlist(unname(COMPONENT_MODULES[components]), recursive = FALSE)

        # only include modules that have been used and have an Rmd
        used <- Filter(function(module) {
          module$id %in% names(common$meta) && !is.null(module$rmd_file)
        }, modules)

        module_rmds <- lapply(used, function(module) {
          rmd_vars <- list()
          if (!is.null(module$rmd_function)) {
            rmd_vars <- do.call(module$rmd_function, list(common))
          }
          knit_params <- c(file = module$rmd_file, lapply(rmd_vars, printVecAsis))
          c(do.call(knitr::knit_expand, knit_params), "")
        })

        intro_rmd <- knitr::knit_expand("Rmd/userReport_intro.Rmd", date = Sys.Date())
        rmd <- unlist(strsplit(c(intro_rmd, "", unlist(module_rmds)), "\n"))

        # split very long lines e.g. from large vectors as R can't run them
        long_lines <- which(nchar(rmd) > 4000)
        for (l in rev(long_lines)) {
          rmd <- append(rmd[-l], strwrap(rmd[l], 4000), l - 1)
        }

        rmd_file <- tempfile(pattern = "session_", fileext = ".Rmd")
        writeLines(rmd, rmd_file, useBytes = TRUE)

        if (input$rmdFileType == ".Rmd") {
          file.copy(rmd_file, file, overwrite = TRUE)
        } else {
          output_format <- switch(
            input$rmdFileType,
            ".pdf" = rmarkdown::pdf_document(),
            ".html" = rmarkdown::html_document(),
            ".docx" = rmarkdown::word_document()
          )
          # show the code without running it
          output_format$knitr$opts_chunk$eval <- FALSE
          result_file <- rmarkdown::render(rmd_file,
                                           output_format = output_format,
                                           output_dir = tempdir(),
                                           quiet = TRUE,
                                           encoding = "UTF-8")
          file.rename(result_file, file)
        }
      }
    )

  }
)}
