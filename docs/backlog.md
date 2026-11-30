# Backlog

## Overseas territories

In Natural Earth, France includes French Guiana, which borders Brazil. With a
border-to-border distance, Brazil would count as a neighbouring country of France.

Lead: use a dataset that separates metropolitan France from its overseas
territories (Countries brick).

## Remove the schema dumper initializer

`config/initializers/schema_dumper.rb` keeps the PostGIS `spatial_ref_sys` table
out of `db/schema.rb`. Delete it when activerecord-postgis-adapter is added
(Countries brick): the adapter already ignores that table.
