library(httr2)
library(dplyr)
library(jsonlite)
source("src/panel.R", local = TRUE)

api <- "https://statistikdatabasen.scb.se/api/v2/tables"
boundary_url <- paste0("https://www.scb.se/contentassets/",
                       "3443fea3fa6640f7a57ea15d9a372d33/shape_svenska_260225.zip")

get_json <- function(url, query = list(), body = NULL) {
  req <- do.call(req_url_query, c(list(request(url)), query))
  if (!is.null(body)) req <- req_body_json(req, body)
  req |> req_timeout(100) |> req_retry(max_tries = 3) |>
    req_perform() |> resp_body_json(simplifyVector = FALSE)
}

fetch <- function(id, codes, selections, start = 2012L, lang = "en") {
  endpoint <- paste(api, tolower(id), sep = "/")
  message("Fetching ", id)
  meta <- get_json(paste0(endpoint, "/metadata"), list(lang = lang))
  available <- function(dim) names(meta$dimension[[dim]]$category$label)
  years <- available("Tid")
  years <- years[as.integer(years) >= start & as.integer(years) < as.integer(format(Sys.Date(), "%Y"))]
  if (!length(years) && identical(id, "TAB6481")) return(NULL)
  stopifnot(length(years) > 0, all(codes %in% available("Region")))
  selection <- c(list(Region = codes, Tid = years), selections)
  stopifnot(setequal(names(selection), meta$id))
  for (key in names(selection)) stopifnot(all(selection[[key]] %in% available(key)))
  body <- list(selection = lapply(names(selection), function(key) {
    list(variableCode = key, valueCodes = as.list(selection[[key]]))
  }))
  cube <- get_json(paste0(endpoint, "/data"), list(lang = lang, outputFormat = "json-stat2"), body)
  indices <- lapply(cube$id, function(dim) {
    index <- unlist(cube$dimension[[dim]]$category$index)
    if (is.null(names(index))) index else names(sort(index))
  })
  names(indices) <- unlist(cube$id)
  grid <- do.call(expand.grid, c(rev(indices), list(stringsAsFactors = FALSE)))
  if (is.null(names(cube$value))) {
    stopifnot(length(cube$value) == nrow(grid))
    grid$value <- vapply(cube$value, function(x) if (is.null(x)) NA_real_ else as.numeric(x), numeric(1))
  } else {
    grid$value <- NA_real_
    grid$value[as.integer(names(cube$value)) + 1L] <- as.numeric(unlist(cube$value))
  }
  grid$year <- as.integer(grid$Tid)
  grid$source <- id
  grid$updated <- substr(meta$updated, 1, 10)
  grid
}

normalize <- function(rows, metric) {
  transmute(rows, code = Region, year, metric = .env$metric, value, source, updated)
}

refresh <- function(destination = "data") {
  staging <- tempfile(".scb-", tmpdir = dirname(destination))
  dir.create(staging)
  on.exit(unlink(staging, recursive = TRUE))
  archive <- file.path(staging, "scb.zip")
  download.file(boundary_url, archive, mode = "wb", quiet = TRUE)
  inner <- unzip(archive, "Kommun_Sweref99TM.zip", exdir = staging)
  boundaries <- sf::st_read(paste0("/vsizip/", normalizePath(inner)), quiet = TRUE)
  boundaries <- sf::st_make_valid(sf::st_transform(boundaries, 4326))
  names(boundaries)[1:2] <- c("code", "municipality")
  codes <- boundaries$code
  stopifnot(length(codes) == 290L, !anyDuplicated(codes), all(grepl("^[0-9]{4}$", codes)))
  sf::st_write(boundaries, file.path(staging, "municipalities.geojson"), quiet = TRUE,
               layer_options = "COORDINATE_PRECISION=5")

  old_pop <- fetch("TAB5169", codes, list(Forandringar = "100", Period = "hel", Kon = "1+2", ContentsCode = "000002Z9"))
  new_pop <- fetch("TAB6481", codes, list(Forandringar = "100", Period = "hel", Kon = "TotSa", ContentsCode = "000007TB"))
  population <- bind_rows(old_pop, new_pop) |> normalize("population")
  growth <- population |> arrange(code, year) |> group_by(code) |>
    mutate(value = if_else(year == lag(year) + 1 & lag(value) > 0,
                           100 * (value / lag(value) - 1), NA_real_), metric = "growth") |>
    ungroup()
  income <- fetch("TAB3554", codes, list(Kon = "1+2", Alder = "tot20+", Inkomstklass = "TOT", ContentsCode = "HE0110J8"),
                  start = 2015L, lang = "sv") |> normalize("income")
  employment <- fetch("TAB6383", codes, list(Kon = "1+2", UtbNiv = "000", BakgrVar = "25-34", ContentsCode = "000007K3")) |>
    normalize("employment")
  education <- fetch("TAB3981", codes,
                     list(Alder = "tot16-74", UtbildningsNiva = c(as.character(1:7), "US"), Kon = c("1", "2"),
                          ContentsCode = "UF0506A1")) |>
    group_by(Region, year, source, updated) |>
    summarise(value = if (anyNA(value) || sum(value) == 0) NA_real_
              else 100 * sum(value[UtbildningsNiva %in% c("5", "6", "7")]) / sum(value),
              .groups = "drop") |> normalize("education")

  panel <- bind_rows(population, growth, income, employment, education) |>
    filter(metric != "growth" | year > min(population$year)) |>
    arrange(metric, year, code) |>
    mutate(value = round(value, 6), municipality = boundaries$municipality[match(code, codes)])
  stopifnot(!anyDuplicated(panel[c("code", "year", "metric")]), !anyNA(panel$municipality),
            all(is.na(panel$value) | is.finite(panel$value)),
            all(with(panel, is.na(value[metric %in% c("education", "employment")]) |
                       between(value[metric %in% c("education", "employment")], 0, 100))))
  validate_panel_coverage(panel, codes)
  write.csv(panel, file.path(staging, "indicators.csv"), row.names = FALSE, na = "", fileEncoding = "UTF-8")
  write_json(list(retrieved = as.character(Sys.Date()), boundary_url = boundary_url),
             file.path(staging, "snapshot.json"), pretty = TRUE, auto_unbox = TRUE)
  for (filename in c("municipalities.geojson", "indicators.csv", "snapshot.json")) {
    if (!file.rename(file.path(staging, filename), file.path(destination, filename))) {
      stop("Could not replace snapshot file: ", filename)
    }
  }
}

if (sys.nframe() == 0L) refresh()
