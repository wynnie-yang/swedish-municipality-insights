source("../src/panel.R")

testthat::test_that("each municipality is represented in all available indicator years", {
  panel <- read_panel("../data/indicators.csv")
  boundaries <- sf::st_read("../data/municipalities.geojson", quiet = TRUE)
  testthat::expect_equal(nrow(boundaries), 290L)
  testthat::expect_true(all(sf::st_is_valid(boundaries)))
  testthat::expect_equal(sf::st_crs(boundaries)$epsg, 4326L)
  testthat::expect_true(all(sf::st_geometry_type(boundaries) %in% c("POLYGON", "MULTIPOLYGON")))
  testthat::expect_equal(nrow(validate_panel_coverage(panel, boundaries$code)), nrow(panel))
  names_by_code <- setNames(boundaries$municipality, boundaries$code)
  testthat::expect_identical(panel$municipality, unname(names_by_code[panel$code]))
  wrong <- panel
  wrong$code[1] <- wrong$code[2]
  testthat::expect_error(validate_panel_coverage(wrong, boundaries$code), "every municipality")
})

testthat::test_that("all growth rates use the correct adjacent population rows", {
  panel <- read_panel("../data/indicators.csv")
  pop <- subset(panel, metric == "population")
  growth <- subset(panel, metric == "growth")
  current <- merge(growth, pop[c("code", "year", "value")], by = c("code", "year"),
                   suffixes = c("_growth", "_current"))
  prior <- transform(pop[c("code", "year", "value")], year = year + 1L)
  joined <- merge(current, prior, by = c("code", "year"))
  testthat::expect_equal(nrow(joined), nrow(growth))
  testthat::expect_true(all(abs(joined$value_growth - 100 * (joined$value_current / joined$value - 1)) < 0.00000051))
})

testthat::test_that("source-year choices preserve compatible years and fall back when needed", {
  panel <- read_panel("../data/indicators.csv")
  years <- indicator_years(panel, "employment")
  testthat::expect_identical(years, 2024:2022)
  testthat::expect_identical(select_compatible_year(years, "2023"), 2023L)
  testthat::expect_identical(select_compatible_year(years, "2025"), 2024L)
  testthat::expect_identical(select_compatible_year(years, NULL), 2024L)
  ranked <- indicator_year(panel, "income", 2024L)
  testthat::expect_true(all(diff(ranked$value[!is.na(ranked$value)]) <= 0))
})
