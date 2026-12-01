# Builds the tutorial cards for the two tracks, from each tutorial's own front matter.
# Used by tutorials.qmd (the overview) and the two track pages,
# tutorials/data-science/index.qmd and tutorials/command-line/index.qmd:
#   source(here::here("tutorials", "_tracks.R"))
# Anything dated in the future is a draft: it's left off the cards and listed
# under "Coming next" without a link. The leading underscore keeps Quarto from
# rendering this file.

read_track <- function(files, number_field) {
  items <- lapply(files, \(f) {
    m <- rmarkdown::yaml_front_matter(f)
    # A path from the project root, so the link works from any page
    m$href <- paste0("/", sub(paste0("^", here::here(), "/"), "", f))
    m$number <- as.numeric(m[[number_field]])
    m
  })
  items[order(vapply(items, \(m) m$number, numeric(1)))]
}
published <- function(items) Filter(\(m) as.Date(m$date) <= Sys.Date(), items)
drafts    <- function(items) Filter(\(m) as.Date(m$date) >  Sys.Date(), items)

capitalise <- function(x) paste0(toupper(substring(x, 1, 1)), substring(x, 2))

tutorial_cards <- function(items, label, open = TRUE) {   # open: show the cards straight away
  if (length(items) == 0) return(invisible())
  cat(sprintf('\n<details class="pub-group"%s>\n<summary>Latest: %s</summary>\n\n', if (open) " open" else "", items[[length(items)]]$title))
  cat("::: {.tutorial-cards}\n\n")
  for (m in items) {
    tags <- paste(sprintf("[%s]{.article-tag}", unlist(m$categories)), collapse = " ")
    cat(
      "::: {.pub-card .tutorial-card}\n",
      sprintf("[%s %s]{.pub-year}\n\n", label, m$number),
      sprintf("### [%s](%s) {.pub-title}\n\n", m$title, m$href),
      sprintf("%s\n\n", capitalise(sub("^Tutorial [0-9]+: ", "", m$subtitle))),
      sprintf("%s\n\n", tags),
      ":::\n\n", sep = ""
    )
  }
  cat(":::\n\n</details>\n\n")
}

upcoming <- function(numbers, texts) {
  cat("::: {.series-upcoming}\n")
  for (i in seq_along(numbers)) {
    cat("::: {.upcoming-item}\n",
        sprintf("[%s]{.upcoming-number}\n", numbers[i]),
        sprintf("[%s]{.upcoming-text}\n", texts[i]),
        ":::\n\n", sep = "")
  }
  cat(":::\n")
}

r_track   <- read_track(Sys.glob(here::here("tutorials", "0*", "*.qmd")), "order")
cli_track <- read_track(Sys.glob(here::here("tutorials", "command-line", "*", "index.qmd")), "series-part")

# One line for the overview: how many are published, and the newest
track_status <- function(items, label) {
  p <- published(items)
  if (length(p) == 0) return("Coming soon.")
  latest <- p[[length(p)]]
  sprintf("%d %s so far. Latest: [%s](%s).", length(p),
          if (length(p) == 1) tolower(label) else paste0(tolower(label), "s"),
          latest$title, latest$href)
}
