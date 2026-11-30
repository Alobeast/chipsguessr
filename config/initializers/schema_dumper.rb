# spatial_ref_sys belongs to the PostGIS extension: enable_extension creates and
# fills it. Dumping it would make db:schema:load try to drop and recreate it.
ActiveRecord::SchemaDumper.ignore_tables += [ "spatial_ref_sys" ]
