# Swedish Municipality Insights

Compare municipal population, income, employment and education using official statistics for all 290 Swedish municipalities.

## Problem

Public-sector analysts and market researchers often need both a national overview and a like-for-like comparison of local areas. The dashboard keeps the indicator, geography, reference year and population definition visible while analysts move from a map to trends and export.

## Features

- Search municipalities and compare up to eight at a time.
- Explore an interactive national choropleth, same-year comparisons and historical trends.
- Export all available years of the selected indicator for the selected municipalities as CSV. Import the `code` column as text to preserve leading zeroes in spreadsheet software.
- Inspect source tables, release dates, definitions and coverage.
- Follow three worked examples on population planning, income profiles and the interpretation of indicators with different denominators.

## Demo

[Try the live dashboard](https://01a257bd-2811-fdfb-71a3-988230d1b6b3.share.connect.posit.cloud/) to explore the map, compare municipalities, and download CSV data.

Run the dashboard locally with the included SCB snapshot.

![Dashboard map showing Swedish municipalities and indicator filters](assets/dashboard.png)

![Median earned income trends for selected municipalities](assets/trends.png)

## Data and methodology

Source: Statistics Sweden. The snapshot includes year-end population and growth, median earned income, the employed share for ages 25–34, and post-secondary attainment for ages 16–74. The boundaries are SCB’s thematic municipal layer. [Indicator definitions, tables and geographic treatment](docs/methodology.md)

## Architecture

`src/refresh.R` retrieves PxWeb tables, transforms the boundary layer, computes derived indicators, and writes a validated snapshot to `data/`. `src/panel.R` provides selection, display formatting and worked cases. `app.R` renders the Shiny interface with Leaflet and Plotly. Its stylesheet lives in `app/`.

## Install and run

Use R 4.4.3. On Linux, install the GDAL, GEOS, PROJ and UDUNITS development libraries for `sf`. From the repository root:

```sh
Rscript -e 'renv::restore(prompt=FALSE)'
Rscript -e 'shiny::runApp(".", host="127.0.0.1", port=8761)'
```

Open [the local dashboard](http://127.0.0.1:8761).

## Reproducibility

```sh
Rscript -e 'testthat::test_dir("tests", stop_on_failure=TRUE)'
Rscript -e 'source("src/refresh.R"); refresh()'
```

Use the included data for the exact snapshot and the refresh command for current source releases. Compare the updated CSV rows and table metadata before replacing a published version.

## Limitations

Income uses nominal SEK. The map uses a simplified 2023 boundary layer for thematic display. The panel begins in 2012 to avoid major earlier municipal changes and preserves the values as reported for each year. Small boundary adjustments and the disclosure-control method change in population figures from 2025 affect comparability. The dashboard supports descriptive comparisons.

## License and author

MIT for project code. Statistics Sweden releases the statistical and boundary inputs under CC0. The renv bootstrap retains its [upstream MIT license](renv/LICENSE). [Source and licensing notes](docs/methodology.md)

Author: Wynnie Yang
