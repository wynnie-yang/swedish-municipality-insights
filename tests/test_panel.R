library(testthat)
source("../src/panel.R")

test_that("the snapshot preserves all municipality joins and unique keys", {
  panel <- read_panel("../data/indicators.csv")
  boundaries <- jsonlite::read_json("../data/municipalities.geojson")
  codes <- vapply(boundaries$features, function(feature) feature$properties$code, character(1))
  expect_length(codes, 290L)
  expect_true(setequal(codes, panel$code))
  expect_true(all(nchar(panel$code) == 4L))
  expect_equal(anyDuplicated(panel[c("code", "metric", "year")]), 0L)
  expect_true(all(panel$year >= 2012))
})

test_that("SCB comparison and derived growth match the source panel", {
  panel <- read_panel("../data/indicators.csv")
  population <- indicator_year(panel, "population", 2024)
  expect_equal(population$value[population$code == "0580"], 168035)
  expect_equal(population$value[population$code == "0581"], 144980)
  earlier <- indicator_year(panel, "population", 2023)
  growth <- indicator_year(panel, "growth", 2024)
  actual <- growth$value[growth$code == "0580"]
  expected <- 100 * (168035 / earlier$value[earlier$code == "0580"] - 1)
  expect_equal(actual, expected, tolerance = 1e-6)
  expect_equal(length(case_studies(panel)), 3L)
})

test_that("unavailable values, percentages and nominal SEK have clear labels", {
  expect_equal(format_value(c(10487, NA_real_), "population"), c("10,487", "Unavailable"))
  expect_equal(format_value(1.2, "growth"), "1.2%")
  expect_equal(format_value(311.4, "income"), "311.4k SEK")
  expect_equal(nrow(indicator_year(read_panel("../data/indicators.csv"), "income", 2001)), 0L)
})
