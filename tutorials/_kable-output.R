# Show R's tables as formatted kable tables on the data science tutorial pages.
# Each tutorial loads this in a hidden chunk:
#   source(here::here("tutorials", "_kable-output.R"))
# The code readers see and type is unchanged; in RStudio they still get the
# usual console output. The leading underscore keeps Quarto from rendering it.
#
# Shown as tables: data frames and tibbles (long ones cut to their first rows,
# like the console), table() and matrix results, ANOVA summaries, Tukey's test,
# pairwise test grids, and named number vectors. Printed text such as glimpse(),
# str() and test results (t.test(), chisq.test(), ...) is left as it is.
# To keep one chunk's console output (to show a tibble's column types, say),
# give it the chunk option  #| render: !expr knitr::normal_print

library(knitr)
options(knitr.kable.NA = "NA")   # missing values show as NA, as in the console

show_kable <- function(x, ...) knit_print(kable(x, ...))

# p-values as R prints them: anything below 2.2e-16 shows as "<2e-16"
fmt_p <- function(p, digits = 3) {
  out <- p   # keeps a matrix's shape
  out[] <- vapply(p, \(v) if (is.na(v)) "" else if (v < 2.2e-16) "<2e-16" else format(signif(v, digits)), "")
  out
}

# Data frames and tibbles: up to 30 rows in full; longer ones show the first 10,
# with a note of how many there are, as the console does
registerS3method("knit_print", "data.frame", function(x, ...) {
  n <- nrow(x)
  if (n <= 30) return(show_kable(as.data.frame(x)))
  table_md <- paste(kable(as.data.frame(utils::head(x, 10))), collapse = "\n")
  asis_output(paste0(table_md, "\n\n*First 10 of ", format(n, big.mark = ","), " rows.*\n"))
})

registerS3method("knit_print", "table", function(x, ...) {
  if (is.character(x)) x[is.na(x)] <- ""   # summary() tables pad short columns with NA; R prints those blank
  show_kable(x)
})
registerS3method("knit_print", "matrix", function(x, ...) show_kable(x))

registerS3method("knit_print", "summary.aov", function(x, ...) {
  d <- as.data.frame(x[[1]])
  rownames(d) <- trimws(rownames(d))
  d[["Sum Sq"]]  <- format(d[["Sum Sq"]], digits = 4)
  d[["Mean Sq"]] <- format(d[["Mean Sq"]], digits = 4)
  d[["F value"]] <- ifelse(is.na(d[["F value"]]), "", sprintf("%.2f", d[["F value"]]))
  d[["Pr(>F)"]]  <- fmt_p(d[["Pr(>F)"]])
  show_kable(d, align = "r")
})

registerS3method("knit_print", "TukeyHSD", function(x, ...) {
  d <- as.data.frame(x[[1]])
  d[c("diff", "lwr", "upr")] <- lapply(d[c("diff", "lwr", "upr")], \(v) sprintf("%.0f", v))
  d[["p adj"]] <- ifelse(d[["p adj"]] < 1e-7, "<1e-07", sprintf("%.4f", d[["p adj"]]))
  show_kable(d, align = "r")
})

registerS3method("knit_print", "pairwise.htest", function(x, ...) {
  m <- x$p.value
  show_kable(ifelse(is.na(m), "-", fmt_p(m, digits = 2)), align = "r")
})

# A named vector of numbers (such as two sample sizes) as a one-row table
registerS3method("knit_print", "numeric", function(x, ...) {
  if (is.null(names(x)) || length(x) < 2) return(normal_print(x))
  show_kable(as.data.frame(as.list(x)), align = "r")
})
