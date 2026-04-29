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

## Live app

https://roarstovner.github.io/TEPS_master_andrespraak/

Served via GitHub Pages from the `gh-pages` branch. The app runs entirely in
the visitor's browser (WebR / shinylive) — no R server. First load is ~30 MB
and cached afterwards.

## Redeploying

The `gh-pages` branch contains the contents of `site/`, which is generated
from `app/` by `shinylive::export()`. To update the live app after editing
`app/app.R` or rebuilding the data:

```r
shinylive::export("app", "site")
```

```bash
WORK=$(mktemp -d)
git worktree add --detach "$WORK"
( cd "$WORK"
  git checkout gh-pages
  find . -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
  cp -a "$OLDPWD/site/." .
  touch .nojekyll
  git add -A
  git commit -m "Deploy shinylive site"
  git push origin gh-pages )
git worktree remove "$WORK"
```
