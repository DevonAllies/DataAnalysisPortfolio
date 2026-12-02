# Shared code for publications.qmd (the overview) and its three pages,
# publications/papers.qmd, publications/articles.qmd and publications/medium.qmd:
#   source(here::here("publications", "_pubs.R"))
# Papers and Medium posts come from _data/publications.json (built by
# scripts/fetch_publications.py, so no network at render time); site articles
# come from each writing/<name>/index.qmd's own front matter. Articles dated in
# the future are drafts and are left out. The leading underscore keeps Quarto
# from rendering this file.

pubs_data <- jsonlite::fromJSON(here::here("_data", "publications.json"), simplifyVector = FALSE)
pubs <- pubs_data$publications
medium <- pubs_data$articles
total_cites <- sum(vapply(pubs, \(p) if (is.null(p$cited_by)) 0 else p$cited_by, numeric(1)))

site_articles <- lapply(
  list.files(here::here("writing"), pattern = "^index\\.qmd$", recursive = TRUE, full.names = TRUE),
  \(f) {
    m <- rmarkdown::yaml_front_matter(f)
    m$href <- paste0("/writing/", basename(dirname(f)), "/index.qmd")   # from the root, so it works from any page
    m
  })
site_articles <- Filter(\(m) as.Date(m$date) <= Sys.Date(), site_articles)
site_articles <- site_articles[order(vapply(site_articles, \(a) as.character(a$date), ""), decreasing = TRUE)]

fmt_date <- function(d) format(as.Date(d), "%d %B %Y")

# Papers list me as "Allies D" or "Allies DL": match on surname
my_position <- function(authors) which(startsWith(unlist(authors), "Allies "))[1]

format_authors <- function(authors) {
  authors <- unlist(authors)
  n <- length(authors)
  pos <- my_position(authors)
  shown <- head(authors, 3)
  if (!is.na(pos) && pos <= 3) shown[pos] <- paste0("**", shown[pos], "**")
  out <- paste(shown, collapse = ", ")
  if (!is.na(pos) && pos > 3) out <- paste0(out, ", … **", authors[pos], "**")
  if (n > max(3, if (is.na(pos)) 0 else pos)) out <- paste0(out, ", et al.")
  out
}

paper_card <- function(p) {
  ref <- paste0("*", p$journal, "*. ", p$year)
  if (!is.null(p$volume)) ref <- paste0(ref, ";", p$volume)
  if (!is.null(p$issue))  ref <- paste0(ref, "(", p$issue, ")")
  if (!is.null(p$pages))  ref <- paste0(ref, ":", p$pages)
  links <- c(
    if (!is.null(p$doi))   sprintf("[DOI](https://doi.org/%s){.btn .btn-sm .btn-primary}", p$doi),
    if (!is.null(p$pmid))  sprintf("[PubMed](https://pubmed.ncbi.nlm.nih.gov/%s/){.btn .btn-sm .btn-outline-primary}", p$pmid),
    if (!is.null(p$pmcid)) sprintf("[Free full text](https://pmc.ncbi.nlm.nih.gov/articles/%s/){.btn .btn-sm .btn-outline-primary}", p$pmcid)
  )
  pos <- my_position(p$authors)
  role <- if (is.na(pos)) "" else sprintf("Author %d of %d · ", pos, length(p$authors))
  cites <- if (is.null(p$cited_by)) "" else sprintf("Cited %d times", p$cited_by)
  cat(
    "::: {.pub-card}\n",
    sprintf("[%s]{.pub-year}\n\n", p$year),
    sprintf("### %s {.pub-title}\n\n", p$title),
    sprintf("[%s]{.pub-authors}\n\n", format_authors(p$authors)),
    sprintf("%s\n\n", ref),
    sprintf("[%s%s]{.pub-meta}\n\n", role, cites),
    paste(links, collapse = "\n"), "\n",
    ":::\n\n", sep = "")
}

article_card <- function(a) {
  tags <- paste(sprintf("[%s]{.article-tag}", unlist(a$categories)), collapse = " ")
  cat(
    "::: {.pub-card .article-card}\n",
    sprintf("[%s]{.pub-year}\n\n", fmt_date(a$date)),
    sprintf("### %s {.pub-title}\n\n", a$title),
    sprintf("%s\n\n", a$subtitle),
    sprintf("%s\n\n", tags),
    sprintf("[Read the article](%s){.btn .btn-sm .btn-primary}\n", a$href),
    ":::\n\n", sep = "")
}

medium_card <- function(a) {
  tags <- paste(sprintf("[%s]{.article-tag}", unlist(a$tags)), collapse = " ")
  cat(
    "::: {.pub-card .article-card}\n",
    sprintf("[%s · %d min read]{.pub-year}\n\n", fmt_date(a$date), a$minutes),
    sprintf("### %s {.pub-title}\n\n", a$title),
    sprintf("%s\n\n", a$excerpt),
    sprintf("%s\n\n", tags),
    sprintf("[Read on Medium](%s){.btn .btn-sm .btn-primary}\n", a$url),
    ":::\n\n", sep = "")
}

# One line for the overview: how many, and the newest
status_line <- function(n, noun, latest_title, latest_href = NULL) {
  latest <- if (is.null(latest_href)) sprintf("*%s*", latest_title) else sprintf("[%s](%s)", latest_title, latest_href)
  sprintf("%d %s%s so far. Latest: %s.", n, noun, if (n == 1) "" else "s", latest)
}
