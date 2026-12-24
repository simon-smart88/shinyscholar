### **Module:** ***Session Code***

**BACKGROUND**
Via the *Session Code* module, the user can download files that document the analyses run in a given *shinyscholar* session (including executable code that can reproduce them).  This functionality supports reproducible science.

**IMPLEMENTATION**

Here, the user can download documented code that corresponds to the analyses run in the current session of *shinyscholar*. Two formats are available for download: a Quarto document (.qmd) or an HTML report (.html). The .qmd format is an executable file that will reproduce the analysis when run in an R session; it is composed of plain text and R code “chunks”. Simply open the .qmd in RStudio, click on “Run” in the upper-right corner, and run chunk by chunk or all at once, or render it with `quarto::quarto_render()`. To learn more, see <a href="https://quarto.org/" target="_blank">quarto.org</a>. The HTML report contains the same code in a format that can be viewed in a web browser. If *Include outputs?* is selected, the code is run and the report also contains the outputs, such as plots and maps, with the code hidden in folded sections. Uploaded or downloaded data is reused from the session, so the code that loads it is shown but not run. If it is not selected, the report only contains the code.

The *shinyscholar* session code .qmd file is composed of a chain of code chunks with module functions that are for internal use in *shinyscholar*. Each of these functions corresponds to a single module that the user ran during the session. To see the internal code for these module functions, click on the links in the .qmd file. Users are encouraged to write custom code in the .qmd directly to modify their analysis, and even modify the module function code to further customize.

***Notes***
To render the session code, <a href="https://quarto.org/docs/get-started/" target="_blank">Quarto</a> must be installed. It is included with recent versions of RStudio.
