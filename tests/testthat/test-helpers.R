if (suggests){
  test_that("Check check_url functions as expected", {
    expect_warning(check_url("https://www.a-very-stupid-and-silly-website.com/"), "https://www.a-very-stupid-and-silly-website.com/ is offline")
  })

  test_that("Check check_url functions as expected", {
    skip_on_cran()
    expect_is(check_url("https://www.google.com"), "httr2_response")
  })
}

test_that("Check asyncLog functions as expected", {
  expect_error(asyncLog(FALSE, "message", type = "error"), "message")
  expect_warning(asyncLog(FALSE, "message", type = "warning"), "message")
  expect_equal(asyncLog(TRUE, "message", type = "error"), "message")
})

test_that("Check printVecAsis function works as expected", {
  expect_equal(printVecAsis(1) , 1)
  expect_equal(printVecAsis("a") , "\"a\"")
  expect_equal(printVecAsis(c(1, 2, 3)) , "c(1, 2, 3)")
  expect_equal(printVecAsis(c("a", "b", "c")) , "c(\"a\", \"b\", \"c\")")
  expect_equal(printVecAsis(NULL) , "NULL")

  date_in <- as.Date("2025-01-01")
  date_out <- eval(parse(text=printVecAsis(date_in)))
  expect_identical(date_in, date_out)
})

if (suggests){
  test_that("Check writeLog navigates to the module given by go_to", {
    callbacks <- list()
    local_mocked_bindings(
      shinyalert = function(..., callbackJS = NULL) {
        callbacks[[length(callbacks) + 1]] <<- list(callbackJS)
      },
      .package = "shinyalert"
    )
    logger <- shiny::reactiveVal("")

    shiny::isolate({
      writeLog(logger, type = "error", "short message", go_to = "select_query")
      writeLog(logger, type = "error", strrep("a long message ", 10), go_to = "plot_hist")
      writeLog(logger, type = "error", "no navigation")
    })

    expect_match(callbacks[[1]][[1]], "a[data-value=\"select\"]", fixed = TRUE)
    expect_match(callbacks[[1]][[1]], "input[value=\"select_query\"]", fixed = TRUE)
    expect_match(callbacks[[2]][[1]], "a[data-value=\"plot\"]", fixed = TRUE)
    expect_match(callbacks[[2]][[1]], "input[value=\"plot_hist\"]", fixed = TRUE)
    expect_null(callbacks[[3]][[1]])
    expect_true(grepl("short message", shiny::isolate(logger())))
  })

  test_that("Check writeLog ignores go_to when there is no logger", {
    expect_error(writeLog(NULL, type = "error", "message", go_to = "select_query"), "message")
  })
}
