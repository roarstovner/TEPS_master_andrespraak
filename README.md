# TEPS — andrespråk & flerspråklighet hit-search

Pipeline that scans the merged TEPS master's-thesis corpus (`data/masters.RDS`,
3435 theses) for keywords related to **norsk som andrespråk** and
**flerspråklighet**, attaches boolean hit columns, and serves a Shiny browser
for the matches.

## Repository layout

```
R/search_hits.R          # regex patterns + tag_hits()
data-raw/build_hits.R    # tags the corpus, writes outputs
data/masters.RDS         # input (snapshot from ../TEPS_master/)
data/masters_hits.RDS    # input + hit columns
data/masters_hits.csv    # CSV of just the hits
app/app.R                # Shiny browser
app/data/masters_hits.RDS  # bundled copy for self-contained deploy
```

## Hit columns added

| column              | type | meaning |
|---------------------|------|---------|
| `hit_andresprak`    | lgl  | matches `andrespråk*`, `norsk som andrespråk`, `second language`, `L2`, `NOA` |
| `hit_flersprak`     | lgl  | matches `flerspråk*` / `fleirspråk*`, `tospråk*`, `multilingu*`, `plurilingu*`, `bilingu*`, `minoritetsspråk*` |
| `hit_any`           | lgl  | either of the above |
| `hit_terms`         | chr  | comma-separated names of the patterns that fired |
| `hit_in_title_only` | lgl  | hit, but only in title / title_alt (abstract added no new term or was NA) |

All matching is case-insensitive and applied to `title`, `title_alt`,
`abstract`, `abstract_alt` joined together.

## Build

```r
Rscript data-raw/build_hits.R
```

Current snapshot: 170 hits (80 andrespråk, 123 flerspråklighet, with overlap).

## Run the app locally

```r
shiny::runApp("app")
```

## Deploy to shinyapps.io

The `app/` directory is self-contained (it bundles its own
`data/masters_hits.RDS`).

```r
rsconnect::deployApp("app", appName = "teps-andresprak")
```

After deploy, the URL will be of the form
`https://<account>.shinyapps.io/teps-andresprak/`. The app's "Download
filtered (.csv)" button serves the currently-filtered subset.
