library(shiny)
library(bslib)
library(DT)
library(htmltools)

# Pattern definitions and highlight helper. Bundled inside app/ so the deployed
# app does not depend on files outside its directory.
patterns_andresprak <- c(
  andrespraak       = "\\bandrespr[aåe]k",
  norsk_som_andre   = "\\bnorsk\\s+som\\s+andrespr[aåe]k",
  second_language   = "\\bsecond[\\-\\s]?language\\b",
  L2                = "\\bL2\\b",
  NOA               = "\\bNOA\\b"
)
patterns_flersprak <- c(
  flersprak         = "\\b(fler|fleir)spr[aåe]k",
  tosprak           = "\\bto[\\-\\s]?spr[aåe]k",
  multilingu        = "\\bmultilingu",
  plurilingu        = "\\bplurilingu",
  bilingu           = "\\bbilingu",
  minoritetssprak   = "\\bminoritetsspr[aåe]k"
)
all_patterns <- c(patterns_andresprak, patterns_flersprak)
combined_re  <- paste(all_patterns, collapse = "|")

highlight <- function(text) {
  if (is.null(text) || is.na(text) || !nzchar(text)) return("")
  esc <- htmltools::htmlEscape(text)
  gsub(paste0("(", combined_re, ")"), "<mark>\\1</mark>",
       esc, perl = TRUE, ignore.case = TRUE)
}

trunc_str <- function(x, n = 120) {
  ifelse(is.na(x), NA_character_,
    ifelse(nchar(x) > n, paste0(substr(x, 1, n - 3), "..."), x))
}

d <- as.data.frame(readRDS("data/masters_hits.RDS"))
d <- d[d$hit_any, , drop = FALSE]
d <- d[order(-d$year, d$institution_short), , drop = FALSE]

ui <- page_sidebar(
  title = "TEPS — andrespråk & flerspråklighet hits",
  theme = bs_theme(bootswatch = "flatly"),
  sidebar = sidebar(
    width = 320,
    checkboxGroupInput("hit_kind", "Hit kind",
      choices = c("Andrespråk" = "andresprak",
                  "Flerspråklighet" = "flersprak"),
      selected = c("andresprak", "flersprak")),
    selectizeInput("institution", "Institution",
      choices = sort(unique(d$institution_short)),
      multiple = TRUE),
    selectizeInput("glu", "GLU",
      choices = sort(unique(stats::na.omit(d$GLU))),
      multiple = TRUE),
    sliderInput("year", "Year",
      min = min(d$year, na.rm = TRUE),
      max = max(d$year, na.rm = TRUE),
      value = range(d$year, na.rm = TRUE),
      step = 1, sep = ""),
    selectizeInput("terms", "Matched terms (any of)",
      choices = sort(names(all_patterns)),
      multiple = TRUE),
    checkboxInput("hide_title_only", "Hide title-only matches", FALSE),
    textInput("free", "Extra text filter (regex, case-insensitive)"),
    hr(),
    downloadButton("download", "Download filtered (.csv)", class = "btn-primary"),
    helpText("Click a row in the table to see the full title, abstract, and metadata.")
  ),
  layout_columns(
    col_widths = c(8, 4),
    card(
      card_header(textOutput("count")),
      DTOutput("tbl")
    ),
    card(
      card_header("Selected thesis"),
      uiOutput("detail")
    )
  )
)

server <- function(input, output, session) {

  filtered <- reactive({
    x <- d
    keep_andre <- "andresprak" %in% input$hit_kind
    keep_fler  <- "flersprak"  %in% input$hit_kind
    if (!keep_andre && !keep_fler) {
      x <- x[0, , drop = FALSE]
    } else {
      mask <- rep(FALSE, nrow(x))
      if (keep_andre) mask <- mask | x$hit_andresprak
      if (keep_fler)  mask <- mask | x$hit_flersprak
      x <- x[mask, , drop = FALSE]
    }
    if (length(input$institution))
      x <- x[x$institution_short %in% input$institution, , drop = FALSE]
    if (length(input$glu))
      x <- x[x$GLU %in% input$glu, , drop = FALSE]
    if (!is.null(input$year))
      x <- x[is.na(x$year) | (x$year >= input$year[1] & x$year <= input$year[2]), , drop = FALSE]
    if (isTRUE(input$hide_title_only))
      x <- x[!x$hit_in_title_only, , drop = FALSE]
    if (length(input$terms)) {
      pat <- paste0("(^|,)(", paste(input$terms, collapse = "|"), ")(,|$)")
      x <- x[grepl(pat, x$hit_terms, perl = TRUE), , drop = FALSE]
    }
    free <- input$free %||% ""
    if (nzchar(free)) {
      blob <- paste(
        ifelse(is.na(x$title), "", x$title),
        ifelse(is.na(x$title_alt), "", x$title_alt),
        ifelse(is.na(x$abstract), "", x$abstract),
        ifelse(is.na(x$abstract_alt), "", x$abstract_alt),
        sep = " | "
      )
      ok <- tryCatch(
        grepl(free, blob, perl = TRUE, ignore.case = TRUE),
        error = function(e) rep(TRUE, length(blob))
      )
      x <- x[ok, , drop = FALSE]
    }
    x
  })

  output$count <- renderText({
    sprintf("%d theses match", nrow(filtered()))
  })

  output$tbl <- renderDT({
    x <- filtered()
    title_disp <- ifelse(is.na(x$title), x$title_alt, x$title)
    out <- data.frame(
      Inst.            = x$institution_short,
      Year             = x$year,
      GLU              = x$GLU,
      Title            = trunc_str(title_disp, 120),
      `Matched terms`  = x$hit_terms,
      Flag             = ifelse(x$hit_in_title_only, "title-only", ""),
      URL              = x$url,
      check.names      = FALSE,
      stringsAsFactors = FALSE
    )
    datatable(
      out,
      selection = "single",
      rownames  = FALSE,
      escape    = FALSE,
      options   = list(pageLength = 25, order = list(list(1, "desc")))
    ) |>
      formatStyle("Flag", color = "darkorange", fontWeight = "bold")
  })

  output$detail <- renderUI({
    sel <- input$tbl_rows_selected
    if (is.null(sel) || !length(sel)) {
      return(em("Select a row above."))
    }
    row <- filtered()[sel, , drop = FALSE]
    tagList(
      h4(HTML(highlight(row$title %||% ""))),
      if (!is.na(row$title_alt) && nzchar(row$title_alt))
        h5(HTML(highlight(row$title_alt))),
      tags$p(
        tags$strong("Institution: "), row$institution_short, " | ",
        tags$strong("Year: "), row$year %||% NA, " | ",
        tags$strong("GLU: "), row$GLU %||% NA, " | ",
        tags$strong("Language: "), row$language %||% NA
      ),
      tags$p(tags$strong("Authors: "), row$authors %||% ""),
      tags$p(tags$strong("URL: "),
             tags$a(href = row$url, target = "_blank", row$url)),
      tags$p(tags$strong("Matched terms: "), row$hit_terms,
             if (row$hit_in_title_only) tags$span(" (title-only match)",
                                                  style = "color:darkorange")),
      hr(),
      tags$h6("Abstract"),
      if (is.na(row$abstract) || !nzchar(row$abstract))
        em("(no abstract in source)")
      else
        HTML(paste0("<p>", highlight(row$abstract), "</p>")),
      if (!is.na(row$abstract_alt) && nzchar(row$abstract_alt)) tagList(
        tags$h6("Abstract (alt language)"),
        HTML(paste0("<p>", highlight(row$abstract_alt), "</p>"))
      )
    )
  })

  output$download <- downloadHandler(
    filename = function() sprintf("masters_hits_filtered_%s.csv", Sys.Date()),
    content  = function(file) {
      utils::write.csv(filtered(), file, row.names = FALSE, fileEncoding = "UTF-8")
    }
  )
}

shinyApp(ui, server)
