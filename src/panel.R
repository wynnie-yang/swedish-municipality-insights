metrics <- data.frame(
  id = c("population", "growth", "income", "employment", "education"),
  label = c("Population", "Population growth", "Median earned income", "Employment", "Post-secondary education"),
  unit = c("people", "%", "SEK thousands", "%", "%"),
  definition = c(
    "Registered residents at the end of the calendar year. SCB applies small disclosure-control adjustments from 2025.",
    "Relative year-over-year change in year-end population. The 2025 value spans SCB’s disclosure-control change.",
    "Median total earned income for residents aged 20 or older who lived in Sweden for the whole year. Values use nominal SEK.",
    "Employed residents aged 25–34 as a percentage of the corresponding BAS population.",
    "Share of residents aged 16–74 with post-secondary or postgraduate education. The denominator includes unknown attainment."
  )
)

read_panel <- function(path = "data/indicators.csv") {
  read.csv(path, colClasses = c(code = "character"), fileEncoding = "UTF-8")
}

format_value <- function(value, id) {
  unit <- metrics$unit[match(id, metrics$id)]
  digits <- if (id == "population") 0 else 1
  number <- formatC(value, big.mark = ",", format = "f", digits = digits)
  suffix <- if (unit == "%") "%" else if (unit == "SEK thousands") "k SEK" else ""
  ifelse(is.na(value), "Unavailable", paste0(number, suffix))
}

indicator_years <- function(panel, id) {
  sort(unique(panel$year[panel$metric == id]), decreasing = TRUE)
}

select_compatible_year <- function(years, current) {
  if (length(current) && current %in% years) as.integer(current) else years[1L]
}

validate_panel_coverage <- function(panel, codes) {
  stopifnot(length(codes) == 290L, !anyDuplicated(codes), all(grepl("^[0-9]{4}$", codes)),
            setequal(unique(panel$metric), metrics$id))
  for (group in split(panel$code, list(panel$metric, panel$year), drop = TRUE)) {
    if (length(group) != length(codes) || !setequal(group, codes)) {
      stop("Each metric and reference year must contain every municipality exactly once.")
    }
  }
  invisible(panel)
}

indicator_year <- function(panel, id, year) {
  rows <- panel[panel$metric == id & panel$year == year, ]
  rows[order(-rows$value, rows$municipality, na.last = TRUE), ]
}

case_studies <- function(panel) {
  last <- function(id) max(panel$year[panel$metric == id & !is.na(panel$value)])
  get <- function(id, year, codes) {
    rows <- indicator_year(panel, id, year)
    format_value(rows$value[match(codes, rows$code)], id)
  }
  year <- min(last("population"), 2024L)
  peers <- c("0580", "0581")
  population <- get("population", year, peers)
  growth <- get("growth", year, peers)
  income_year <- last("income")
  income_set <- get("income", income_year, c("0162", "0180", "1280"))
  employment_year <- min(last("employment"), last("education"))
  employment_set <- get("employment", employment_year, c("2480", "1280"))
  education_set <- get("education", employment_year, c("2480", "1280"))
  list(
    list("Planning for population growth",
         sprintf("In %s, Linköping and Norrköping had %s and %s registered residents, respectively. Their annual population changes were %s and %s. Use both measures to distinguish service scale from recent growth.", year, population[1], population[2], growth[1], growth[2])),
    list("Comparing municipal income profiles",
         sprintf("In %s, median earned income was %s in Danderyd, %s in Stockholm and %s in Malmö. The values describe individuals aged 20+ who lived in Sweden all year. Use the comparison to frame a market profile. Housing costs and purchasing power require separate measures.", income_year, income_set[1], income_set[2], income_set[3])),
    list("Reading indicators with different denominators",
         sprintf("In %s, employment among ages 25–34 was %s in Umeå and %s in Malmö. Post-secondary attainment for ages 16–74 was %s and %s, respectively. Use each comparison within its own indicator. These aggregates cannot establish whether education explains the employment difference.", employment_year, employment_set[1], employment_set[2], education_set[1], education_set[2]))
  )
}
