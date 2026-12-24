# shinyscholar (v0.5.0)

[![R CMD check](https://github.com/simon-smart88/shinyscholar/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/simon-smart88/shinyscholar/actions/workflows/R-CMD-check.yaml)
[![CRAN Status](https://www.r-pkg.org/badges/version/shinyscholar)](https://cran.r-project.org/package=shinyscholar)
[![CRAN Downloads](https://cranlogs.r-pkg.org/badges/shinyscholar)](https://cran.r-project.org/package=shinyscholar)
[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.15078704.svg)](https://doi.org/10.5281/zenodo.15078704)

<img src="https://raw.githubusercontent.com/simon-smart88/shinyscholar/master/inst/shiny/www/logo.png" width="259" height="300" align="right" style="border:10px solid white;">

Shinyscholar creates a skeleton R Shiny application that can be used to create complex applications that are modular, meet academic standards of attribution and are reproducible 
outside of the application. By using *shinyscholar*, to create a template application, developers will be encouraged to produce applications that are maintainable and run reliably
without having to learn software development best-practices from scratch. *shinyscholar* was [forked](https://github.com/wallaceEcoMod/wallace/tree/51a3ebe10ffd797fc36ad2d2cf8245b014d11b41)
from `{wallace}` v2.0.5 ([CRAN](https://cran.r-project.org/package=wallace), [website](https://wallaceecomod.github.io/wallace/index.html)) a modular platform for reproducible 
modelling of species distributions. Specifically, it harnesses the higher-level structure and core attributes of Wallace but removes its discipline-specific features, yielding a 
generic template for developers to make their own applications. We are very grateful to the contributors to `{wallace}` and the features retained from it and the new features 
added in *shinyscholar* are described in `NEWS`. 

*Shinyscholar* also contains an example application with four components (Select, Plot, Reproduce, Template) each of which contain one or more modules (`select_query`, 
`select_async`, `select_user`, `plot_hist`, `plot_scatter`, `plot_auto`, `rep_quarto`, `rep_renv`, `rep_refPackages` and `template_create`) and their code is found in the 
`inst/shiny/modules` directory. Each of the modules in the Select and Plot components calls a function with the same name that is found in the `R` directory. The `select_query`
module and underlying function is the most complex, containing various components for handling errors, both in the module and in the function. The other modules are very simple 
but included to demonstrate how multiple components and modules can be used. The Reproduce component is used to generate a Quarto document that reproduces the analysis 
conducted in the application. The Template component can be used to produce and download a template version of an app with the same features.

To use *shinyscholar* to create new applications you can install with the following R code:

```R
install.packages("shinyscholar")
```

Or via Github with:

```R
install.packages("remotes")
pak::pak("simon-smart88/shinyscholar")
```

To run the example application requires additional packages and this can be achieved with:

```R
install.packages("shinyscholar", dependencies = TRUE)
library(shinyscholar)
run_shinyscholar()
```

## Justification
Shiny apps lower the barrier for entry for users to complete complex analyses, by enabling online access to the rich ecosystem of R packages through a graphical user interface. 
However, often apps produced by academics do not follow best practices in software development or open science. If apps become popular, more features are requested and developers 
move onto new roles, it may become difficult to maintain their codebase. If users cannot reproduce their analyses outside of the application, it prevents them from modifying 
analyses to suit their particular use-case, makes it harder to understand the analysis and limits their ability to use the results in publications. Additionally, it may not 
be possible to determine which R packages are being used in the application, making it more onerous to cite the packages in publications. Other packages exist for creating 
templates of shiny apps, e.g. `{golem}` and `{rhino}` but these are more generic and do not contain features specifically for use by academics.

`{wallace}` addressed these shortcomings and the attributes of *shinyscholar* are built upon those of `{wallace}`. Apps built using *shinyscholar* should maintain these characteristics:

* **accessible**: lowers barriers to implementing complex modular `{shiny}` apps for scientific analysis by providing an intuitive graphical user interface
* **open**: the code is free to use and modify (GPL 3.0) and can be viewed from inside the application
* **expandable**: users can author and contribute modules that enable new methodological options
* **flexible**: options for user uploads and downloads of results
* **interactive**: includes an embedded zoomable `{leaflet}` map, sortable `{DF}` data tables, and visualizations of results
* **instructive**: features guidance text that educates users about theoretical and analytical aspects of each step in the workflow
* **reproducible**: users can download a Quarto .qmd file that when run reproduces the analysis, or an HTML report, and also save sessions and load them later
* **reliable**: modules and their underlying functions are tested using `{testthat}`, `shiny::testServer()` and `{shinytest2}`

## Use cases
Shinyscholar is aimed towards creating applications for complex analyses that have several steps and where there may be multiple options for each step e.g. where the data is 
sourced from, which model is used or how the results are plotted. It is probably not suitable for use if you have never developed a shiny app before, but if you have developed 
a simple app which is growing in complexity, it should be fairly straightforward to migrate your code across. 

### Examples

In addition to Wallace, two applications have been developed using shinyscholar as a template:

* *Disagapp* is for conducting disaggregation regression analyses, used to generate high resolution predictions from data aggregated at a county or state level. 
The repository is at https://github.com/simon-smart88/disagapp and it is deployed to https://disagapp.le.ac.uk/ 
* *MetaInsight* is for conducting network meta-analyses, used to determine the most effective medical treatment where multiple options exist. 
The repository is at https://github.com/CRSU-Apps/MetaInsight/ and it is deployed to https://crsu.shinyapps.io/MetaInsight/ 

## Using shinyscholar as a template

### License
Shinyscholar is licensed under the GPLv3 license and consequently any apps made using shinyscholar must be licensed under the same license. 

### Initialisation
The `create_template()` function can be used to create the template for a new app. For example, the following call will produce a folder called `demo` in your Documents folder 
and create an app containing two components (load and plot) each containing two modules. You can choose whether certain features are included in the overall app by setting the 
`include_*` parameters and also whether each module contains mapping, result, rmarkdown and save functionality by setting the parameters inside the `modules` dataframe. 
`common_objects` contains the name of objects shared between modules and will be available inside all of the modules as e.g. `common$raster`. See [this section](#commonr) 
for more details on the `common` data structure.

You can also generate a template app using the Template component of the app either run locally with `run_shinyscholar()` or at https://simonsmart.shinyapps.io/shinyscholar/ 

```R
modules <- data.frame(
"component" = c("load", "load", "plot", "plot"),
"long_component" = c("Load data", "Load data", "Plot data", "Plot data"),
"module" = c("user", "database", "histogram", "scatter"),
"long_module" = c("Upload your own data", "Query a database to obtain data", "Plot the data as a histogram", "Plot the data as a scatterplot"),
"map" = c(TRUE, TRUE, FALSE, FALSE),
"result" = c(FALSE, FALSE, TRUE, TRUE),
"qmd" = c(TRUE, TRUE, TRUE, TRUE),
"save" = c(TRUE, TRUE, TRUE, TRUE),
"download" = c(FALSE, FALSE, TRUE, TRUE),
"async" = c(FALSE, TRUE, FALSE, FALSE))

common_objects = c("raster", "histogram", "scatter")

shinyscholar::create_template(path = file.path("~", "Documents"), 
                              name = "demo", 
                              author = "Simon E. H. Smart", 
                              include_map = TRUE,
                              include_table = TRUE,
                              include_code = TRUE,
                              analytics = FALSE,
                              common_objects = common_objects, 
                              cached_objects = c("raster"),
                              modules = modules, 
                              install = TRUE)
```

This creates a directory with the following structure:

```
├── DESCRIPTION                                                 Define dependencies
├── inst
│   └── shiny
│       ├── common.R                                            Data objects shared between modules
│       ├── global.R                                            Loads package and modules
│       ├── ui_helpers.R                                        Functions to create module UI
│       ├── server.R                                            App server
│       ├── ui.R                                                App UI
│       ├── modules 
│       │   ├── core_code.R                                     Displays code
│       │   ├── core_intro.R                                    Produces introductory walkthrough
│       │   ├── core_load.R                                     Loads app
│       │   ├── core_mapping.R                                  Creates map
│       │   ├── core_save.R                                     Saves app
│       │   ├── load_database.md                                Module guidance 
│       │   ├── load_database.R                                 Module UI and server
│       │   ├── load_database.qmd                               Reproduces the module
│       │   ├── load_database.yml                               Module configuration
│       │   ├── ... (repeated for other modules)
│       ├── Rmd
│       │   ├── gtext_load.Rmd                                  Guidance text for each component
│       │   ├── gtext_plot.Rmd
│       │   ├── gtext_rep.Rmd
│       │   ├── references.Rmd                                  Template for rep_refPackages
│       │   ├── text_about.Rmd                                  Main panel on intro tab
│       │   ├── text_how_to_use.Rmd                             Detailed instructions
│       │   ├── text_intro_tab.Rmd                              Sidebar on intro tab
│       │   ├── text_loadsesh.Rmd                               Guidance for loading
│       │   ├── text_team.Rmd                                   Lists developers
│       │   └── userReport_intro.qmd                            Introduction to markdown
│       └── www
│           ├── css
│           │   └── styles.css
│           ├── favicon.ico
│           ├── js
│           │   └── shinyjs-funcs.js
│           └── logo.png
├── R
│   ├── helper_functions.R                                      Various utility functions
│   ├── run_demo.R                                              Function to run app
│   ├── load_database_f.R                                       Function for each module
│   ├── load_user_f.R
│   ├── plot_histogram_f.R
│   └── plot_scatter_f.R
└── tests
    └── testthat
        ├── test-load_user.R                                    Tests for each module
        ├── test-load_database.R
        ├── test-plot_histogram.R
        └── test-plot_scatter.R

```

### Installation
`create_template()` creates the file structure of a package and if `install` is set to `TRUE` it will be installed automatically. If you prefer to install manually, run 
`devtools::install_local(path = "~/Documents/demo", force=TRUE)` (assuming as in the example above the app was initiated in `~/Documents/demo`). You need to repeat this process after making 
changes to the app, or if using Rstudio, use Ctrl+Shift+B or Command+Shift+B. Now you can run the app using `shiny::runApp(system.file('shiny', package='demo'))` or `demo::run_demo()`.

### Development

#### Modules
The `component` and `module` columns in the `modules` dataframe are combined to create an identifier for each module, e.g.` load_user` which is used to name the module files and functions within 
them. In the following text `<identifier>` is used as a placeholder for the identifier of the module. After installing the initial version, the modules only contain skeleton code. Four files for 
each module are created in `/inst/shiny/modules`; `<identifier>.R` contains the shiny code; `<identifier>.qmd` reproduces the module; `<identifier>.md` contains guidance on how to use the module; 
`<identifier>.yml` is a configuration file. Each module calls a function named `<identifier>` which is found in `/R` in a file named `<identifier>_f.R`. It may be helpful to familiarise yourself 
with the code for the existing application either by viewing the files in `/inst/shiny/modules` or by using the Code tab in the example app.

##### .R

This is the main module file and contains the UI and server components as well as any other functionality specified at initialisation. 

The `<identifier>_module_ui` function can be developed just like a normal UI function inside a shiny app, but only contains input widgets (e.g. `selectInput()` or `numericInput()`) and the input 
ids need wrapping inside `ns()` to create ids that are unique to the module. The template contains an `actionButton` which when clicked runs the code inside the `*_module_server` function. 
If the computations performed by the module are simple, then you could choose to remove the `actionButton()` so that the `observeEvent()` runs reactively whenever the inputs are changed. 
The `plot_auto` and `plot_semi` modules in the example app demonstrate how this can be achieved.

The `<identifier>_module_server` function contains an `observeEvent()` which is run when the `actionButton()` in the UI is clicked. 

* Inside the `observeEvent()` there is a consistent structure to the code:
  * In the *warning* block, examine inputs to check that they are as expected and issue warnings if not using `common$logger |> writeLog()` See the documentation of `shinyscholar::writeLog()` for more details.
  * In the *function call* block, pass `common` objects created by other modules and `input` values to the module function.
  * In the *load into common* block, store the result(s) of the function call in the relevant `common` object.
  * In the *metadata* block, store any relevant input metadata which is required to reproduce the function call in the `common$meta$<identifier>` object. This can be semi-automated using 
  the `metadata()` function once you have finished developing the module.
  * In the *trigger* block, `trigger()` is called which can be used to trigger actions elsewhere in the module or app using `watch()`. This should not need editing.
* In the *result* block, use the relevant `input` values or `common` objects to produce `render*` objects which will be passed to the `_module_result` function.
* In the *return* block, the current `input` values can be stored as a `list` inside the `save` function e.g. `select_date = input$date` when the app is saved and then retrieved when 
the app is loaded using various `updateInput` functions inside the `load` function e.g. `updateSelectInput(session, "date", selected = state$select_date`). This can be done automatically 
by calling `save_and_load()` either for all the modules or a single module.

If `modules$result` is `TRUE`, the module contains a `<identifier>_module_result` function, containing the `*Output()` functions which would normally be included in the UI function. 
As in the `<identifier>_module_ui` function, the object ids need wrapping inside `ns()`.

If `include_map` is `TRUE` and `modules$map` is `TRUE`, the module contains a `<identifier>_module_map` function. `map` is a `leafletProxy()` object created in the main server function so leaflet
functions can be piped to it e.g. `map |> addRasterImage()` 

If `modules$qmd` is `TRUE`, the module contains a `<identifier>_module_qmd` function, which creates a list of objects which are passed to the module's .qmd file to reproduce the step in the
analysis. The module's markdown is only included in the user's markdown if the module has been used, which is determined by whether the module has stored any
metadata in `common$meta$<identifier>`.
Writing this code can be semi-automated using the `metadata()` function once you have finished developing the module.

##### .qmd
This is a template for the Quarto document that can be used to reproduce the module. Objects from the `*_module_qmd` function are passed into this template when the user downloads the 
report. If `module_setting` is added to the list in `*_module_qmd` then the value will be substituted for `{{module_setting}}` inside the .qmd. Values are inserted using `dput()` so character 
strings are quoted automatically.

The HTML report can optionally include the outputs of the code, in which case the code is run when the report is rendered. Objects listed in `cached_objects` 
(set in `create_template()` or by editing `cached_objects` in `rep_quarto.R`) are taken from `common` instead of being recreated, which is useful for data uploaded by the 
user or objects that are slow to create. Any chunk that assigns a cached object (e.g. `raster <- ...`) is shown but not run, so code in the same chunk that is needed later 
should be placed in a separate chunk. Some objects need converting before they can be saved, for example the example app uses `terra::wrap()` for `SpatRaster`s.

##### .md
This is a guidance document to explain the theoretical background behind the module and how it has been implemented. It should contain instructions on how to use the module, which functions the 
module uses and references to relevant literature.

##### .yml
This is a configuration file used when the modules are loaded. Add any R packages used inside the module or the function that it calls to `package` so that they can be cited. Package names should 
be included without quotation marks e.g. `package: [dplyr, shiny]`. The `short_name` field is used to generate the UI for selecting which module to use. By default it uses the `module` column of 
the `modules` dataframe but you may wish to edit this for clarity.

##### Module function
Each module calls a function named `<identifier>` which is found in `/R` in a file named `<identifier>_f.R` which performs the computation of the module. Creating this function separately to the 
shiny functionality is advantageous because it is easier to test, separates reactivity from computation, is easier to document, and because it can be called from inside the .Rmd file. Messages can 
be posted to the log from inside these functions if it is passed `common$logger` but this should set to `NULL` by default so that message are printed to the console when the function is used outside 
of the application. See [`/R/select_query_f.R`](https://github.com/simon-smart88/shinyscholar/blob/c63a7776263d1c8610de7b7e5ead671d87789c37/R/select_query_f.R#L35) for an example.

#### Components
Each component has a skeleton guidance document located in `inst/shiny/Rmd` e.g. `gtext_plot.Rmd` which you should use to describe the functionality of the component in general and also include any 
relevant references. 

#### server.R and ui.R
These should not require substantial editing unless you wish to change the layout or appearance of the app. One exception is the block of code in `server.R` that creates the table because this is 
shared between modules. 

#### Analytics
If `analytics = TRUE` is used in `create_template()`, the app can record which modules are used with Google Analytics 4. On their first visit, users are asked for consent
and their response is stored in a cookie. Analytics are only enabled once you set your measurement ID (e.g. `"G-XXXXXXXXXX"`) in `GOOGLE_ANALYTICS_ID` in `global.R` and
a message is shown in the log until you do. The measurement ID is not secret, as it is included in the page sent to every user, so it is fine to commit it to your repository.
The code is in `inst/shiny/modules/core_analytics.R` and was adapted from [MetaInsight](https://github.com/CRSU-Apps/MetaInsight).

#### Theme
The colour of elements in the app are controlled by the theme present in the `bslib::bs_theme()` function inside `ui.R`. The default theme used is `spacelab`, but you can choose your own from 
https://bootswatch.com/.

#### common.R
This file contains the data structure that is shared between modules and you can add extra objects as you wish. `common` is an [R6 class](https://r6.r-lib.org/) which is similar to a `list()` 
but items in it must be declared in this file before you use them in the app. Any type of object can be stored in `common`, i.e. dataframes, plots, strings etc. By default, all the objects in 
`common` are created as `NULL` but you may wish to change these to load a default value. Objects inside `common` are not reactive by default, but you can make them `reactiveVal` or `reactiveValues`,
for example like `common$logger`. Objects in `common` can also be functions, for example in the demonstration app, `common$add_map_layer()` is used to add a layer to `common$map_layers`.

#### Loading app state
During development, it is often necessary to run the app to manually test functionality and in a complex application, it may take a long time to get the app into a state where the module in 
development can be used. The save and load functionality provides a mechanism to speed up this process, as the app can be saved prior to a module being tested, allowing the state to be 
restored quickly if the module contains fatal errors. You can preload the saved file by passing `load_file` to the `run_<app name>` function, but this requires the most recent changes 
to be installed. Alternatively to run uninstalled changes, create a `load_file_path` variable containing a path to the save file, then use `shiny::runApp('inst/shiny')` or click the 
"Run App" button in Rstudio.

#### Testing
One test file for each module is created by `create_template()` and placed in `tests/testthat/`. It contains one unit test for the function which checks that it returns `NULL` (or a list
for asynchronous modules) and one module test which runs the module and checks that its trigger fires and that one of the objects in `common` remains set as `NULL`. During development of the modules, you should add tests to check the function runs as expected, returns
errors when it cannot run and that the function runs when called from the app.

##### Unit tests
Unit tests should be added for each function called by each module to ensure that it produces the intended output and returns errors appropriately. These tests are run in the conventional manner
by `{testthat}`. 

##### Module tests
Modules can be tested without `{shinytest2}` by using `shiny::testServer()`, which runs the module server function directly without starting the app or a browser, so these tests are
much faster and more reliable than end-to-end tests. Helper functions in `tests/testthat/helper_module_server.R` load the module and create a fresh `common` object, which can be populated
with any objects the module requires. Inside the test, inputs are set with `session$setInputs()` and then the state of `common` can be checked directly:

```R
test_that("{testServer}: plot_hist module creates a histogram", {
  common <- test_common()
  shiny::testServer(module_server("plot_hist"), args = list(common = common), {
    # error when no raster loaded
    session$setInputs(bins = "20", pal = "YlOrRd", run = 1)
    expect_true(grepl("Please load a raster file", common$logger()))
    expect_null(common$histogram)

    # objects can be added to common inside the test
    common$raster <- raster
    common$meta$select_user$name <- "bio"
    session$setInputs(run = 2)
    expect_is(common$histogram, "function")
    expect_equal(common$meta$plot_hist$bins, 20)
    expect_is(output$hist, "list")
    expect_equal(session$returned$save(), list(bins = "20", pal = "YlOrRd"))
  })
})
```

JavaScript is not run inside these tests, so functionality relying on it (e.g. `{shinyjs}`) needs to be tested end-to-end. As the package needs to be loaded for the helpers to work,
tests should be run using `devtools::test()` or `devtools::test_active_file()`.

##### End-to-end testing
End-to-end testing is used to validate that the app itself functions and uses `{shinytest2}`. Tests can be recorded using `shinytest2::record_test()` but the snapshot functionality of the package
does not work well with the architecture of this package. Recording tests is still a useful way to record the input names required to navigate through the app though. `common` is made available 
for use inside tests by using `common <- app$get_value(export = "common")` so you can check that objects are in the expected state after running a module. This method is quite flaky however and 
if it does not work, alternatively `common` can be accessed by using the save functionality:

```R
app$set_inputs(main = "Save")
save_file <- app$get_download("core_save-save_session", filename = save_path)
common <- readRDS(save_file)
```

Entries in the logger can be accessed using `logger <- app$get_value(export = "logger")` and you can check that messages are reaching it using `expect_true(grepl("*<message>*", logger))`.

#### Automatic and semi-automatic modules
The default behaviour of requiring an `actionButton` to be pressed every time a module is run may not always be appropriate or desirable. It is possible to alter the architecture of the modules 
to run either automatically when certain conditions are met (e.g. after another module runs) or semi-automatically so that pressing the button once is required, but afterwards any changes in 
inputs automatically rerun the module. Examples of how to achieve this were added in v0.2.6 in the `plot_auto` and `plot_semi` modules in the example app. In the case of the automatic module, 
the `common$meta$plot_auto$used` flag is set inside the `renderPlot` which ensures that while the module runs automatically, it will only be included in the reproducible version if the module's 
results have been viewed by the user.

#### Adding extra modules
Further modules can be added using `create_module()` which creates the four files for the module and the test and function files. The module configuration file is added to the end of 
the component's modules in `base_module_configs` in `global.R` and may need adjusting to the relevant position for the analysis since this vector controls the order of chunks within the Rmarkdown output. Any extra data 
objects that the modules creates must be added to `common.R`. The intro tab also needs manually updating found in `inst/shiny/Rmd/text_intro_tab.Rmd`.

#### Adding extra components
To add a new component, several manual steps are required. Edit the `COMPONENTS` vector in `global.R` to add `<short name> = "<long name>"` for the new component in the relevant position. The long name is used as the heading for the component in the reproducible report. In `ui.R`, search for
`window_title` and then insert `nav_panel("<long name>", value = "<short name>"),` in the relevant position of the other components. Then also in `ui.R` search for `insert_modules_ui` and 
add `insert_modules_ui("<short name>", "<long name>"),` in the relevant position. Finally add modules as explained in the section above.

#### Asynchronous modules
Support for asynchronous operations was added in v0.2.0 using the new `ExtendedTask` feature added in `{shiny}` v1.8.1. This has the advantage of allowing long-running operations to run in 
the background whilst the app remains responsive to the user and any other users connected to the same instance. Running modules asynchronously increases complexity however and requires several
changes to structure of modules and the app itself. The `select_async` module contains an implementation that is functionally identical to `select_query` but runs asynchronously. 

##### Running tasks
`common$tasks` is a list that stores details of all the asynchronous tasks. Each task is added to the list above the `observeEvent()` in the `<identifier>_module_server` function as 
`common$tasks$<identifier>`. The task contains the module's function wrapped by `mirai::mirai()` and bound to a `bslib::bind_task_button()` which disables the button when the task is running:

```R
common$tasks$<identifier> <- ExtendedTask$new(function(...) {
  mirai::mirai(run(...), environment(), .args = list(run = <identifier>))
}) |> bslib::bind_task_button("run")
```

The task is invoked inside the `observeEvent()` by calling `common$tasks$<identifier>$invoke()` with the arguments of the module's function. As in the default implementation, metadata should be 
stored at this point when the function is called.

##### Logging
Because the asynchronous tasks are run in a different R session, `common$logger` is no longer accessible from inside the module's function and therefore cannot be used to send messages to the 
logger directly. Instead, an `async` parameter needs to be added to the function and error messages can be passed to `return(async |> asyncLog("message", type = "error"))` which returns the 
error when used asynchronously or passes the message to `stop()` when not used asynchronously, for example in the .qmd.

##### Receiving results
A separate `observe()` named `results` is required to listen for the result of the task available at `common$tasks$<identifier>$result()` but to prevent endless loops, we must stop the observer 
from functioning once the results are calculated by calling `results$suspend()` and reactivate it prior to the task being invoked using `results$resume()`. Inside `results`, the class of the 
object returned by the function should be checked and either passed to `common$logger` if it is an error message or stored in `common` as in the default implementation. 

##### Mapping
In the default implementation, only the mapping function of the currently selected module can be called, which prevents the result of an asynchronous task being added to the map. 
Instead `map` is passed as an argument to the module server function and then called once the result has been produced using `do.call("<identifier>_module_map", list(map, common))`.

##### Testing
Asynchronous modules can be tested with `shiny::testServer()` in exactly the same way as other modules. After each call to `session$setInputs()`, the helpers wait for any running tasks
in `common$tasks` to complete and for the results to be loaded into `common`, so no extra code is needed in the test.

For end-to-end tests using `{shinytest2}`, the task needs to started using `app$click(selector = "#<identifier>-run")`. `{shinytest2}` cannot detect that an asynchronous task is running and so the `timeout` parameter of 
`shinytest2::AppDriver()` must be set to allow sufficient time for the function to run. An `input` value should be set inside `results` using 
`shinyjs::runjs("Shiny.setInputValue('<identifier>-complete', 'complete');")` which can then be detected inside the test using `app$wait_for_value(input = "<identifier>-complete")` 
to indicate that the task has completed.

## Acknowledgments
shinyscholar was developed as part of a project to develop digital tools for modelling infectious diseases [funded by Wellcome](https://wellcome.org/news/digital-tools-climate-sensitive-infectious-disease) 
at the [University of Leicester](https://le.ac.uk/). The version of Wallace that shinyscholar was derived from was funded by the [Global Biodiversity Information Facility](https://www.gbif.org/), 
[National Science Foundation](https://www.nsf.gov/) and [NASA](https://www.nasa.gov/).

## Notes for Windows users

### PDF download of session code
If PDF downloading of session code is not working for you, please follow the following instructions, taken from <a href="https://github.com/rstudio/shiny-examples/issues/34" target="_blank">here</a>:
     - Step 1: Download and Install MiKTeX from http://miktex.org/2.9/setup
     - Step 2: Run `Sys.getenv("PATH")` in R studio. This command returns the path where Rstudio is trying to find pdflatex.exe. In Windows (64-bit), it should return "C:\Program Files\MiKTeX 2.9\miktex\bin\x64\pdflatex.exe". 
     If pdflatex.exe is not located in this location Rstudio gives this error code 41.
     - Step 3: To set this path variable run: `Sys.setenv(PATH=paste(Sys.getenv("PATH"),"C:/Program Files/MiKTeX 2.9/miktex/bin/x64/",sep=";"))`.

### Only for Github installation
If you are using Windows, please download and install <a href="https://cran.r-project.org/bin/windows/Rtools/" target="_blank">RTools</a> before installing the `devtools` package. 
After you install RTools, please make sure you add "C:\Rtools\bin" to your PATH variable (instructions <a href="https://stackoverflow.com/questions/29129681/create-zip-file-error-running-command-had-status-127/29480538#29480538" target="_blank">here</a>). 
Additionally, when using `devtools` on Windows machines, there is a known <a href="https://github.com/r-lib/devtools/issues/1298" target="_blank">bug</a> that sometimes results 
in the inability to download all package dependencies. If this happens to you, please install the packages and their dependencies directly from CRAN.
