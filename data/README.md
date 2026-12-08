# SCB snapshot

`indicators.csv` is a municipality-by-indicator-by-year panel. Its columns are `code`, `year`, `metric`, `value`, `source`, `updated` and `municipality`. Import `code` as text to preserve leading zeroes. A blank numeric value means unavailable.

`municipalities.geojson` contains 290 WGS84 features keyed by `code`. `snapshot.json` records the retrieval date and shape archive URL. [Source and license](../docs/methodology.md)

Author: Wynnie Yang
