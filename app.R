library(shiny)
library(bslib)
library(leaflet)
library(plotly)
source("src/panel.R", local = TRUE)

panel <- read_panel()
boundaries <- sf::st_read("data/municipalities.geojson", quiet = TRUE)
snapshot <- jsonlite::read_json("data/snapshot.json")
municipalities <- unique(panel[c("code", "municipality")])
municipalities <- municipalities[order(municipalities$municipality), ]
municipality_options <- setNames(municipalities$code, municipalities$municipality)

ui <- page_fluid(
  lang = "en",
  title = "Swedish Municipality Insights",
  theme = bs_theme(version = 5, bg = "#f4f6f7", fg = "#142a31", primary = "#087e77"),
  includeCSS("app/style.css"),
  div(class = "shell",
      tags$header(class = "hero",
        div(class = "hero-copy", h1("Swedish Municipality Insights"),
            p("Explore population, income, employment and education across Sweden’s 290 municipalities.")),
        div(class = "hero-source", strong("Statistics Sweden"), span(paste("Snapshot", snapshot$retrieved)))),
      layout_sidebar(
        sidebar = sidebar(
          title = "Filters", width = 300,
          selectInput("metric", "Indicator", setNames(metrics$id, metrics$label), selectize = FALSE),
          selectInput("year", "Map and comparison year", choices = indicator_years(panel, "population"), selectize = FALSE),
          selectizeInput("codes", "Municipalities", choices = municipality_options,
                         selected = c("0580", "0581", "0380"), multiple = TRUE,
                         options = list(maxItems = 8, placeholder = "Search municipality name")),
          downloadButton("download", "Download selection", class = "btn-primary"),
          p(class = "fine", "CSV includes every available year for the selected municipalities.")
        ),
        uiOutput("definition"),
        navset_tab(
          id = "view",
          nav_panel("Map",
            div(class = "view-title", h2("Geographic distribution"),
                p("Select a municipality on the map to inspect its value.")),
            leafletOutput("map", height = "565px")),
          nav_panel("Compare",
            div(class = "view-title", h2("Municipality comparison"), p("One reference year and a common indicator definition.")),
            plotlyOutput("comparison", height = "365px"),
            uiOutput("table")),
          nav_panel("Trends",
            div(class = "view-title", h2("Change over time"), p("Compare the full available series for the selected indicator.")),
            plotlyOutput("trend", height = "430px")),
          nav_panel("Use cases", div(class = "cases", lapply(case_studies(panel), function(x) tags$article(h2(x[[1]]), p(x[[2]]))))),
          nav_panel("Sources",
            div(class = "cases",
                h2("Data and definitions"),
                p("Source: Statistics Sweden (SCB). Map boundaries use SCB’s 2023 thematic municipal layer under CC0."),
                p("The series starts in 2012, after the 2011 Storholmen transfer between Vaxholm and Lidingö. Current polygons provide geographic context. The data preserve each year’s reported units, and small boundary adjustments can affect comparisons."),
                p("Indicators use different reference populations and years. Missing or suppressed values remain unavailable. Income is nominal. Changes from 2024 to 2025 in the population series include a disclosure-control method change."),
                tags$a(href = "https://www.scb.se/en/services/open-data-api/", "Statistics Sweden open data"),
                tags$br(),
                tags$a(href = "https://www.scb.se/hitta-statistik/regional-statistik-och-kartor/regionala-indelningar/digitala-granser/", "SCB municipal boundary documentation")))
        )
      ),
      tags$footer("Wynnie Yang")
  )
)

chart_style <- function(p, y_title, x_title = "", category_order = NULL) {
  plotly::layout(p, paper_bgcolor = "#ffffff", plot_bgcolor = "#ffffff",
                 font = list(family = "system-ui, sans-serif", color = "#142a31"),
                 margin = list(l = 62, r = 22, b = 52, t = 14),
                 xaxis = list(title = x_title, gridcolor = "#edf0f1", categoryorder = "array",
                              categoryarray = category_order),
                 yaxis = list(title = y_title, gridcolor = "#edf0f1", automargin = TRUE),
                 legend = list(orientation = "h", y = -0.22)) |>
    config(displaylogo = FALSE, responsive = TRUE)
}

server <- function(input, output, session) {
  observeEvent(input$metric, {
    years <- indicator_years(panel, input$metric)
    year <- select_compatible_year(years, input$year)
    freezeReactiveValue(input, "year")
    updateSelectInput(session, "year", choices = years, selected = year)
  }, ignoreInit = TRUE)
  metric <- reactive(metrics[metrics$id == input$metric, ])
  year_rows <- reactive({
    req(input$metric, input$year)
    req(input$year %in% indicator_years(panel, input$metric), cancelOutput = TRUE)
    indicator_year(panel, input$metric, as.integer(input$year))
  })
  selected <- reactive({
    req(input$metric)
    panel[panel$metric == input$metric & panel$code %in% input$codes, ]
  })

  output$definition <- renderUI({
    req(input$year)
    rows <- year_rows()
    sources <- unique(rows[c("source", "updated")])
    if (input$metric == "growth") {
      sources <- unique(panel[panel$metric == "population" &
                               panel$year %in% c(as.integer(input$year) - 1L, as.integer(input$year)),
                             c("source", "updated")])
    }
    div(class = "definition", h2(metric()$label), p(metric()$definition),
        div(class = "details", span(paste(input$year, "reference year")),
            span(paste(sum(!is.na(rows$value)), "of 290 available")),
            lapply(seq_len(nrow(sources)), function(i) {
              tags$a(href = paste0("https://statistikdatabasen.scb.se/api/v2/tables/", tolower(sources$source[i]), "/metadata?lang=en"),
                     paste(sources$source[i], "· SCB updated", sources$updated[i]), target = "_blank", rel = "noopener")
            })))
  })

  output$map <- renderLeaflet({
    bounds <- unname(sf::st_bbox(boundaries))
    leaflet(boundaries, options = leafletOptions(attributionControl = TRUE, zoomSnap = 0.25)) |>
      addControl("Source: Statistics Sweden (SCB)", position = "bottomleft") |>
      fitBounds(bounds[1], bounds[2], bounds[3], bounds[4], options = list(padding = c(20, 20)))
  })
  observe({
    rows <- year_rows()
    value <- rows$value[match(boundaries$code, rows$code)]
    finite_values <- value[is.finite(value)]
    palette <- c("#dff4e9", "#6cc2ac", "#287a80", "#183c57")
    pal <- if (input$metric == "population") {
      colorBin(palette, domain = finite_values, bins = c(0, 10000, 25000, 50000, 100000, 250000, 500000, Inf),
               na.color = "#d7dce0")
    } else {
      domain <- if (length(finite_values)) range(finite_values) else c(0, 1)
      if (diff(domain) == 0) domain <- domain + c(-1, 1)
      colorNumeric(palette, domain = domain, na.color = "#d7dce0")
    }
    legend <- if (!length(finite_values)) {
      list(colors = "#d7dce0", labels = "Unavailable")
    } else if (input$metric == "population") {
      accents <- c(0, 10000, 25000, 50000, 100000, 250000, 500000)
      labels <- c("< 10,000", "10,000–24,999", "25,000–49,999", "50,000–99,999",
                  "100,000–249,999", "250,000–499,999", "500,000+")
      list(colors = c(pal(accents), if (anyNA(value)) "#d7dce0"),
           labels = c(labels, if (anyNA(value)) "Unavailable"))
    } else list(pal = pal, values = value, na.label = "Unavailable")
    label <- paste0(boundaries$municipality, " · ", format_value(value, input$metric))
    emphasized <- boundaries$code %in% input$codes
    map <- leafletProxy("map", session = session, data = boundaries) |>
      clearShapes() |>
      removeControl("indicator-legend") |>
      addPolygons(fillColor = pal(value), fillOpacity = 0.88, color = ifelse(emphasized, "#12313f", "#fff"),
                  weight = ifelse(emphasized, 2.4, 0.7), opacity = 1, label = label,
                  popup = paste0("<strong>", htmltools::htmlEscape(boundaries$municipality), "</strong><br>",
                                 htmltools::htmlEscape(format_value(value, input$metric))),
                  highlightOptions = highlightOptions(weight = 3, bringToFront = TRUE))
    do.call(addLegend, c(list(map = map, position = "bottomright", title = metric()$unit,
                             layerId = "indicator-legend"), legend))
  })
  output$comparison <- renderPlotly({
    rows <- year_rows()
    rows <- rows[rows$code %in% input$codes & !is.na(rows$value), ]
    validate(need(nrow(rows) > 0L, "Select municipalities with available values."))
    plot_ly(rows, x = ~value, y = ~municipality, type = "bar", orientation = "h",
            marker = list(color = "#087e77"), text = format_value(rows$value, input$metric),
            hovertemplate = "%{y}: %{text}<extra></extra>") |>
      chart_style("", metric()$unit, rev(rows$municipality)) |>
      layout(xaxis = list(rangemode = "tozero"), yaxis = list(categoryorder = "array", categoryarray = rev(rows$municipality)))
  })
  output$table <- renderUI({
    rows <- year_rows()
    rows <- rows[rows$code %in% input$codes, ]
    if (!nrow(rows)) return(NULL)
    tags$table(class = "table values", tags$thead(tags$tr(tags$th("Municipality"), tags$th(metric()$label))),
               tags$tbody(lapply(seq_len(nrow(rows)), function(i) {
                 tags$tr(tags$td(rows$municipality[i]), tags$td(format_value(rows$value[i], input$metric)))
               })))
  })
  output$trend <- renderPlotly({
    rows <- selected()
    validate(need(nrow(rows) > 0 && any(!is.na(rows$value)), "Select municipalities with available values."))
    plot_ly(rows, x = ~year, y = ~value, color = ~municipality, type = "scatter",
            mode = "lines+markers", connectgaps = FALSE,
            colors = c("#087e77", "#315e9d", "#b46530", "#73528b", "#8d4351", "#526d37", "#12627e", "#8e6320"),
            text = format_value(rows$value, input$metric),
            hovertemplate = "%{x}: %{text}<extra>%{fullData.name}</extra>") |>
      chart_style(metric()$unit, "") |>
      layout(xaxis = list(dtick = if (diff(range(rows$year)) < 8) 1 else 2, tickformat = "d"))
  })
  output$download <- downloadHandler(
    filename = function() paste0("scb-municipalities-", input$metric, ".csv"),
    content = function(file) write.csv(selected(), file, row.names = FALSE, na = "", fileEncoding = "UTF-8")
  )
}

shinyApp(ui, server)
