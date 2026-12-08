# Statistics and geographic coverage

| Indicator | Definition | Snapshot reference years | Source |
|---|---|---:|---|
| Population | Registered residents on 31 December, all ages and sexes | 2012–2025 | [TAB5169](https://statistikdatabasen.scb.se/api/v2/tables/tab5169/metadata?lang=en), [TAB6481](https://statistikdatabasen.scb.se/api/v2/tables/tab6481/metadata?lang=en) |
| Population growth | 100 × (current residents / prior-year residents − 1) | 2013–2025 | Derived from population above |
| Median earned income | Residents aged 20 or older who lived in Sweden for the whole year, nominal SEK thousands | 2015–2024 | [TAB3554](https://statistikdatabasen.scb.se/api/v2/tables/tab3554/metadata?lang=sv) |
| Employment | Employed share of the BAS population aged 25–34, all sexes and levels of education | 2022–2024 | [TAB6383](https://statistikdatabasen.scb.se/api/v2/tables/tab6383/metadata?lang=en) |
| Post-secondary education | Categories 5–7 divided by all educational categories, including unknown attainment, ages 16–74 | 2012–2025 | [TAB3981](https://statistikdatabasen.scb.se/api/v2/tables/tab3981/metadata?lang=en) |

The extraction uses study populations supported consistently within each SCB table. Ages 25–34 avoid the employment table’s varying older-age categories. Education uses a published 16–74 age aggregate and explicitly includes unknown qualifications in its denominator. Income begins in 2015, following the period of weaker coverage of Norwegian earned income noted by SCB. Statistics for 2025 population use SCB’s published total and small Cell Key Method adjustments. A growth comparison across 2024–2025 spans this change.

Municipality codes remain four-character strings. The panel joins 290 geometry records to the statistics and excludes county and national aggregates. The lower year limit follows the 2011 Storholmen transfer between Vaxholm and Lidingö. Current polygons provide visual context and small historical adjustments can remain. SCB’s simplified geometry supports thematic display. No areal or boundary-change estimates are derived from it. [SCB municipal changes](https://www.scb.se/contentassets/6a74a52b28994e2bbe23dcdd6754987c/kommunandringar_20230829.pdf)

Missing or suppressed observations stay missing. A gap in a population series prevents year-over-year calculation. The map reports coverage for the selected year and uses a separate fill for unavailable observations. Population map classes use fixed count intervals so their meaning stays consistent when switching years. Other maps use within-year continuous scales and show their own legends. Use the same-year comparison and trend views for cross-municipality and cross-year interpretation. Different indicators have different denominators and release schedules.

Source: Statistics Sweden. The statistical tables and the thematic municipality layer are CC0. The boundary layer is reprojected from SWEREF99 TM to WGS84 and rounded to five decimal places. Runtime libraries are installed separately under their own licenses. [Statistics open data](https://www.scb.se/en/services/open-data-api/) · [Boundary source and license](https://www.scb.se/hitta-statistik/regional-statistik-och-kartor/regionala-indelningar/digitala-granser/)
