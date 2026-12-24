####################### #
# MISC #
####################### #
#' @title printVecAsis
#' @description For internal use. Print objects as character string
#' @param x object to print
#' @return A character string to reproduce the object
#' @keywords internal
#' @export
printVecAsis <- function(x) {
  if (is.numeric(x) && length(x) == 1){
    return(x)
  } else {
    utils::capture.output(dput(x))
  }
}

#' @title check_url
#' @description For internal use. Checks whether a URL is live
#' @param url character. The URL to check
#' @returns An httr2 response if the URL is live
#' @keywords internal
#' @export
check_url <- function(url){
  req <- httr2::request(url)
  resp <- tryCatch(
    req |> httr2::req_perform(),
    httr2_http_404 = function(cnd){NULL},
    httr2_failure = function(cnd){NULL},
    httr2_error = function(cnd){NULL}
  )
  if (is.null(resp)){
    warning(paste0(url, " is offline"))
  }
  return(resp)
}


#' @title Spurious package call to avoid note of functions outside R folder
#' @description For internal use.
#' @param x x
#' @returns No return value, called for side effects
#' @keywords internal
#' @export
spurious <- function(x) {
  bslib::accordion
  DT::renderDataTable
  dplyr::add_count
  httr2::curl_help
  leaflet.extras::removeDrawToolbar
  mirai::mirai
  markdown::html_format
  R6::R6Class
  RColorBrewer::brewer.pal
  rintrojs::introjs
  renv::activate
  rmarkdown::github_document
  shinyAce::is.empty
  shinybusy::add_busy_bar
  shinyWidgets::pickerInput
  shinyjs::disable
  terra::rast
  xml2::as_list
  zip::zipr
  return()
}

####################### #
# SHINY LOG #
####################### #

#' @title writeLog
#' @description For internal use. Add text to a logger
#' @param logger The logger to write the text to. Can be `NULL` or a function
#' @param ... Messages to write to the logger
#' @param type One of `default`, `info`, `error`, `warning`
#' @param go_to character. The id of a module to navigate to when the alert is closed
#' e.g. `select_user`. Only used when `type = "error"`
#' @returns No return value, called for side effects
#' @keywords internal
#' @export
writeLog <- function(logger, ..., type = "default", go_to = NULL) {
  if (is.null(logger)) {
    if (type == "error") {
      stop(paste0(..., collapse = ""), call. = FALSE)
    } else if (type == "warning") {
      warning(paste0(..., collapse = ""), call. = FALSE)
    } else {
      message(paste0(..., collapse = ""))
    }
  } else if (is.function(logger)) {
    if (type == "default") {
      pre <- "> "
    } else if (type == "starting") {
      pre <- paste0(shiny::icon("clock", class = "log_start"), " ")
    } else if (type == "complete") {
      pre <- paste0(shiny::icon("check", class = "log_end"), " ")
    } else if (type == "info") {
      if (nchar(...) < 80){
        shinyalert::shinyalert(..., type = "info")
      } else {
        shinyalert::shinyalert("Please, check Log window for more information ",
                               type = "info")
      }
      pre <- paste0(shiny::icon("info", class = "log_info"), " ")
    } else if (type == "error") {
      # navigate to the selected module when the alert is closed
      callbackJS <- NULL
      if (!is.null(go_to)) {
        component <- sub("_.*", "", go_to)
        callbackJS <- paste0("function() {
          document.querySelector('a[data-value=\"", component, "\"]').click();
          document.querySelector('input[value=\"", go_to, "\"]').click();
        }")
      }
      if (nchar(...) < 80){
        shinyalert::shinyalert(...,
                               type = "error",
                               callbackJS = callbackJS)
      } else {
        shinyalert::shinyalert("Please, check Log window for more information ",
                               type = "error",
                               callbackJS = callbackJS)
      }
      pre <- paste0(shiny::icon("xmark", class = "log_error"), " ")
    } else if (type == "warning") {
      if (nchar(...) < 80){
        shinyalert::shinyalert(...,
                               type = "warning")
      } else {
        shinyalert::shinyalert("Please, check Log window for more information ",
                               type = "warning")

      }
      pre <- paste0(shiny::icon("triangle-exclamation", class = "log_warn"), " ")
    }
    newEntries <- paste0("<br>", pre, ..., collapse = "")
    logger(paste0(logger(), newEntries))
  } else {
    warning("Invalid logger type")
  }
  invisible()
}

#' @title asyncLog
#' @description For internal use. Similar to writeLog but for use inside async
#' functions
#' @param async Whether the function is being used asynchronously
#' @param ... Messages to write to the logger
#' @param type One of `default`, `info`, `error`, `warning`
#' @returns No return value, called for side effects
#' @keywords internal
#' @export
asyncLog <- function(async, ..., type = "default"){
  if (!async) {
    if (type == "error") {
      stop(paste0(..., collapse = ""), call. = FALSE)
    } else if (type == "warning") {
      warning(paste0(..., collapse = ""), call. = FALSE)
    } else {
      message(paste0(..., collapse = ""))
    }
  } else {
    return(as.character(...))
  }
}

#' Collect the text of a function call spanning one or more lines.
#' @noRd
collect_call_text <- function(lines, start_line, start_col) {
  depth <- 0L
  in_quote <- NULL
  escaped <- FALSE
  started <- FALSE
  chunks <- character()

  for (line_idx in seq(start_line, length(lines))) {
    segment <- lines[line_idx]
    if (line_idx == start_line) {
      segment <- substr(segment, start_col, nchar(segment))
    }
    chars <- strsplit(segment, "", fixed = TRUE)[[1]]
    line_handled <- FALSE

    for (i in seq_along(chars)) {
      ch <- chars[i]
      if (!is.null(in_quote)) {
        if (escaped) {
          escaped <- FALSE
        } else if (ch == "\\") {
          escaped <- TRUE
        } else if (ch == in_quote) {
          in_quote <- NULL
        }
      } else if (ch == "#") {
        prefix <- if (i > 1L) paste0(chars[seq_len(i - 1L)], collapse = "") else ""
        chunks <- c(chunks, prefix)
        line_handled <- TRUE
        break
      } else if (ch %in% c("\"", "'", "`")) {
        in_quote <- ch
      } else if (ch == "(") {
        depth <- depth + 1L
        started <- TRUE
      } else if (ch == ")") {
        depth <- depth - 1L
        if (started && depth == 0L) {
          chunks <- c(chunks, paste0(chars[seq_len(i)], collapse = ""))
          return(paste(chunks, collapse = "\n"))
        }
      }
    }

    escaped <- FALSE
    if (!line_handled) {
      chunks <- c(chunks, segment)
    }
  }

  NA_character_
}

#' Extract a static inputId string from a parsed widget call.
#' @noRd
extract_input_id_from_call <- function(call_text) {
  if (is.na(call_text) || !nzchar(call_text)) {
    return(NA_character_)
  }
  expr <- tryCatch(
    parse(text = call_text, keep.source = FALSE)[[1]],
    error = function(e) NULL
  )
  if (is.null(expr) || !is.call(expr)) {
    return(NA_character_)
  }

  args <- as.list(expr)[-1]
  if (length(args) == 0L) {
    return(NA_character_)
  }

  arg_names <- names(args)
  if (!is.null(arg_names) && "inputId" %in% arg_names) {
    id_expr <- args[["inputId"]]
  } else if (is.null(arg_names)) {
    id_expr <- args[[1]]
  } else {
    unnamed_idx <- which(arg_names == "")
    if (length(unnamed_idx) == 0L) {
      return(NA_character_)
    }
    id_expr <- args[[unnamed_idx[1]]]
  }

  while (is.call(id_expr) && identical(id_expr[[1]], as.name("(")) && length(id_expr) == 2L) {
    id_expr <- id_expr[[2]]
  }

  if (is.character(id_expr) && length(id_expr) == 1L && !is.na(id_expr)) {
    return(id_expr)
  }

  if (is.call(id_expr) && length(id_expr) == 2L) {
    callee <- id_expr[[1]]
    is_ns_call <- identical(callee, as.name("ns")) ||
      (is.call(callee) && length(callee) == 3L &&
        identical(callee[[1]], as.name("$")) &&
        identical(callee[[3]], as.name("ns")))
    if (is_ns_call) {
      inner <- id_expr[[2]]
      if (is.character(inner) && length(inner) == 1L && !is.na(inner)) {
        return(inner)
      }
    }
  }

  NA_character_
}

#' Extract Shiny input widget metadata from module source lines.
#' @noRd
extract_input_objects <- function(lines, exclude_file_input = FALSE) {
  input_pattern <- if (exclude_file_input) {
    "^(?!.*(update|fileInput|setInputValue)).*Input"
  } else {
    "^(?!.*(update|setInputValue)).*Input"
  }

  specs <- list(
    list(
      type = "Input",
      indices = grep(input_pattern, lines, perl = TRUE),
      call_pattern = "([A-Za-z0-9_.]+)?Input\\s*\\("
    ),
    list(
      type = "radioButtons",
      indices = grep("^(?!.*update).*radioButtons", lines, perl = TRUE),
      call_pattern = "radioButtons\\s*\\("
    ),
    list(
      type = "materialSwitch",
      indices = grep("^(?!.*update).*materialSwitch", lines, perl = TRUE),
      call_pattern = "materialSwitch\\s*\\("
    )
  )

  results <- list()
  for (spec in specs) {
    for (idx in spec$indices) {
      raw_line <- lines[idx]
      m <- regexpr(spec$call_pattern, raw_line, perl = TRUE)
      if (m == -1L) {
        results[[length(results) + 1L]] <- list(
          raw_line = raw_line,
          object_type = spec$type,
          input_type = NA_character_,
          input_id = NA_character_
        )
        next
      }

      start_col <- as.integer(m)
      matched_text <- substr(raw_line, start_col, start_col + attr(m, "match.length") - 1L)
      input_type <- if (spec$type == "Input") {
        sub("Input\\s*\\($", "", matched_text)
      } else {
        spec$type
      }

      call_text <- collect_call_text(lines, idx, start_col)
      input_id <- extract_input_id_from_call(call_text)

      results[[length(results) + 1L]] <- list(
        raw_line = raw_line,
        object_type = spec$type,
        input_type = input_type,
        input_id = input_id
      )
    }
  }

  results
}
