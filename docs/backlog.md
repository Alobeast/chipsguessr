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

## Miscategorized products in en:crisps

Some Open Food Facts products in `en:crisps` are not chips, e.g. `00001422`,
"Le Jambon de nos Régions" (Fleury Michon), a ham. The snapshot keeps them.

Lead: exclude them later (a list of codes, or a check on other categories)
when building the Chips import.

## Stale products

`Products::Importer` only upserts the products of the snapshot. A product that
leaves the snapshot, or loses all its known countries, keeps its old data and
links.

Lead: delete (or flag) the products missing from the import, in the same
transaction, once rounds reference products.

## Barcode in the image URL

The photo URL (`images.openfoodfacts.org/images/products/<barcode>/...`) shows
the barcode before the guess. Its GS1 prefix hints at a country (e.g. 300-379
is France).

Lead: serve the images through our own proxy, under a URL that hides the code.
