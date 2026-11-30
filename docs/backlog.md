# Backlog

## Overseas territories

In Natural Earth, France includes French Guiana, which borders Brazil. With a
border-to-border distance, Brazil would count as a neighbouring country of France.

Lead: use a dataset that separates metropolitan France from its overseas
territories (Countries brick).

## GEOS in production

The `Dockerfile` does not install libgeos, so rgeo is compiled without GEOS in
production, while it has GEOS locally (`RGeo::Geos.supported?` is true).

Lead: install libgeos (build and runtime) if we do geometric operations in Ruby
(Countries brick / import).

## Shared geometry test helpers

`square`, `multi_polygon_wkt`, `polygon`, `positions`… are copied in several test
files (`country_test.rb`, `countries/importer_test.rb`, `countries/distance_test.rb`).

Lead: extract them into a shared module under `test/support`, as a refactor with
no behaviour change.
