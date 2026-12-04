module Countries
  # All countries as a GeoJSON FeatureCollection string, for display on a map.
  # PostGIS builds the whole document. The geometries are simplified and rounded:
  # they are for display only, distances use the full boundaries.
  class FeatureCollection
    # In degrees (about 5.5 km on the equator). Measured on the 237 countries:
    # 540 KB (190 KB gzipped) instead of 2.2 MB unsimplified, without erasing small countries.
    SIMPLIFY_TOLERANCE_DEGREES = 0.05
    # 3 decimals is about 110 m, well below the simplification tolerance.
    COORDINATE_DECIMALS = 3
    # Left out of the map (they stay in the database): no chips are sold there.
    HIDDEN_ISO_CODES = %w[AQ].freeze

    # json_agg returns NULL when there is no row: COALESCE turns it into [].
    SQL = <<~SQL.freeze
      SELECT json_build_object(
        'type', 'FeatureCollection',
        'features', COALESCE(json_agg(json_build_object(
          'type', 'Feature',
          'properties', json_build_object('iso_code', iso_code, 'name', name),
          'geometry', ST_AsGeoJSON(ST_SimplifyPreserveTopology(boundaries::geometry, ?), ?)::json
        ) ORDER BY iso_code), '[]'::json)
      )::text
      FROM countries
      WHERE iso_code NOT IN (?)
    SQL

    def self.call
      Country.connection.select_value(
        ActiveRecord::Base.sanitize_sql_array([ SQL, SIMPLIFY_TOLERANCE_DEGREES, COORDINATE_DECIMALS, HIDDEN_ISO_CODES ])
      )
    end
  end
end
