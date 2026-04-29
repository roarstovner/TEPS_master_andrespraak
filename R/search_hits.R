library(stringr)
library(dplyr)
library(purrr)
library(tibble)

# Pattern groups. Names are kept short and stable; they end up in `hit_terms`.
patterns_andresprak <- c(
  andrespraak       = "\\bandrespr[aåe]k",                # andrespråk(et|s|lig|leg|tilegnelse), bokmål+nynorsk
  norsk_som_andre   = "\\bnorsk\\s+som\\s+andrespr[aåe]k",
  second_language   = "\\bsecond[\\-\\s]?language\\b",
  L2                = "\\bL2\\b",
  NOA               = "\\bNOA\\b"
)

patterns_flersprak <- c(
  flersprak         = "\\b(fler|fleir)spr[aåe]k",         # flerspråklig(het), fleirspråkleg(heit)
  tosprak           = "\\bto[\\-\\s]?spr[aåe]k",          # tospråklig, tospråkleg, tospråklighet
  multilingu        = "\\bmultilingu",                    # multilingual(ism)
  plurilingu        = "\\bplurilingu",
  bilingu           = "\\bbilingu",
  minoritetssprak   = "\\bminoritetsspr[aåe]k"
)

all_patterns <- c(patterns_andresprak, patterns_flersprak)

# Combine NA-safely, keeping a separator so word boundaries hold across fields.
.combine_text <- function(...) {
  parts <- list(...)
  parts <- lapply(parts, function(x) ifelse(is.na(x), "", as.character(x)))
  do.call(paste, c(parts, sep = " | "))
}

.match_terms <- function(text, patterns) {
  # Returns a character vector (length 1) of matched pattern names, comma-separated.
  hit <- vapply(patterns, function(p) str_detect(text, regex(p, ignore_case = TRUE)),
                logical(1))
  paste(names(patterns)[hit], collapse = ",")
}

tag_hits <- function(d) {
  text_full  <- .combine_text(d$title, d$title_alt, d$abstract, d$abstract_alt)
  text_title <- .combine_text(d$title, d$title_alt)

  # Per-row matched-term lists for full and title-only text.
  terms_full  <- vapply(text_full,  .match_terms, character(1), patterns = all_patterns,
                        USE.NAMES = FALSE)
  terms_title <- vapply(text_title, .match_terms, character(1), patterns = all_patterns,
                        USE.NAMES = FALSE)

  hit_andresprak <- str_detect(text_full,
    regex(paste(patterns_andresprak, collapse = "|"), ignore_case = TRUE))
  hit_flersprak  <- str_detect(text_full,
    regex(paste(patterns_flersprak, collapse = "|"), ignore_case = TRUE))

  hit_andresprak[is.na(hit_andresprak)] <- FALSE
  hit_flersprak[is.na(hit_flersprak)]   <- FALSE

  hit_any <- hit_andresprak | hit_flersprak
  # Title-only: any hit, and the title-text matches equal the full-text matches
  # (i.e. the abstract added no new terms).
  hit_in_title_only <- hit_any & (terms_title == terms_full) & nzchar(terms_title)

  d$hit_andresprak    <- hit_andresprak
  d$hit_flersprak     <- hit_flersprak
  d$hit_any           <- hit_any
  d$hit_terms         <- terms_full
  d$hit_in_title_only <- hit_in_title_only
  d
}

# Wraps regex matches in <mark>...</mark> for the Shiny detail card.
highlight_terms <- function(text, patterns = all_patterns) {
  if (is.na(text) || !nzchar(text)) return("")
  combined <- regex(paste(patterns, collapse = "|"), ignore_case = TRUE)
  str_replace_all(text, combined, function(m) paste0("<mark>", m, "</mark>"))
}
