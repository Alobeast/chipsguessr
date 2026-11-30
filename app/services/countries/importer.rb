module Countries
  # Imports countries from a Natural Earth "Admin 0 – Countries" GeoJSON file.
  #
  # Each territory with a valid ISO_A2_EH code becomes a Country, named with
  # NAME_EN. When several territories share a code, the largest one is kept.
  # Countries are upserted by iso_code, so the import can be run again.
  class Importer
    NAME_FIELD = "NAME_EN"
    ISO_CODE_FIELD = "ISO_A2_EH"

    Report = Data.define(:imported, :skipped)

    UPSERT_SQL = <<~SQL.freeze
      INSERT INTO countries (name, iso_code, boundaries, created_at, updated_at)
      VALUES (?, ?, ST_Multi(ST_GeomFromGeoJSON(?))::geography, now(), now())
      ON CONFLICT (iso_code) DO UPDATE
      SET name = EXCLUDED.name, boundaries = EXCLUDED.boundaries, updated_at = now()
    SQL

    AREA_SQL = "SELECT ST_Area(ST_GeomFromGeoJSON(?)::geography)".freeze

    def self.call(path:)
      new(path:).call
    end

    def initialize(path:)
      @path = path
    end

    def call
      @skipped = []
      countries = keep_largest_per_code(valid_territories)

      Country.transaction { countries.each { |country| upsert(country) } }

      Report.new(imported: countries.size, skipped: @skipped)
    end

    private
      def valid_territories
        features.filter_map do |feature|
          name = feature.dig("properties", NAME_FIELD)
          iso_code = feature.dig("properties", ISO_CODE_FIELD).to_s

          if iso_code.match?(Country::ISO_CODE_FORMAT)
            { name:, iso_code:, geojson: feature.fetch("geometry").to_json }
          else
            skip(name, :invalid_iso_code)
          end
        end
      end

      def keep_largest_per_code(territories)
        territories.group_by { |territory| territory[:iso_code] }.values.map do |group|
          largest = group.one? ? group.first : group.max_by { |territory| area(territory[:geojson]) }
          (group - [ largest ]).each { |territory| skip(territory[:name], :duplicate_iso_code) }
          largest
        end
      end

      def skip(name, reason)
        @skipped << { name:, reason: }
        nil
      end

      def features
        JSON.parse(File.read(@path)).fetch("features")
      end

      def area(geojson)
        connection.select_value(sanitize(AREA_SQL, geojson))
      end

      def upsert(country)
        connection.execute(sanitize(UPSERT_SQL, country[:name], country[:iso_code], country[:geojson]))
      end

      def sanitize(sql, *values)
        ActiveRecord::Base.sanitize_sql_array([ sql, *values ])
      end

      def connection
        Country.connection
      end
  end
end
