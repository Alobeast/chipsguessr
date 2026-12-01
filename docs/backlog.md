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

## Capybara and Chrome storage reset

Capybara 3.40.0 resets Chrome sessions with `Storage.clearDataForOrigin` and the
origin `*`, which Chrome 158 rejects. `test/support/chrome_storage_clear_fix.rb`
sends the test server's origin instead.

Lead: remove the workaround once a Capybara release fixes the reset.
