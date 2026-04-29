suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
})

here <- function(...) file.path("/home/robast/forskning/TEPS_master_andrespraak", ...)

source(here("R/search_hits.R"))

d <- readRDS(here("data/masters.RDS"))
d_hits <- tag_hits(d)

saveRDS(d_hits, here("data/masters_hits.RDS"))
write_csv(filter(d_hits, hit_any), here("data/masters_hits.csv"))

# Bundle a copy for the Shiny app so it deploys self-contained.
dir.create(here("app/data"), showWarnings = FALSE, recursive = TRUE)
saveRDS(d_hits, here("app/data/masters_hits.RDS"))

cat("\n==== Hit summary ====\n")
cat(sprintf("Total theses:           %d\n", nrow(d_hits)))
cat(sprintf("hit_andresprak:         %d\n", sum(d_hits$hit_andresprak)))
cat(sprintf("hit_flersprak:          %d\n", sum(d_hits$hit_flersprak)))
cat(sprintf("hit_any:                %d\n", sum(d_hits$hit_any)))
cat(sprintf("hit_in_title_only:      %d\n", sum(d_hits$hit_in_title_only)))

cat("\nBy institution (hit_any):\n")
print(d_hits |>
        filter(hit_any) |>
        count(institution_short, sort = TRUE))

cat("\nTop matched-term combinations:\n")
print(d_hits |>
        filter(hit_any) |>
        count(hit_terms, sort = TRUE) |>
        head(15))

cat("\nWrote:\n")
cat("  ", here("data/masters_hits.RDS"), "\n")
cat("  ", here("data/masters_hits.csv"), "\n")
cat("  ", here("app/data/masters_hits.RDS"), "\n")
