require "test_helper"

module Countries
  class ImporterTest < ActiveSupport::TestCase
    test "each valid territory becomes a Country, and a Polygon is stored as a MultiPolygon" do
      import [
        feature(name_en: "France", iso: "FR", geometry: polygon(square(lon: 2, lat: 48))),
        feature(name_en: "Norway", iso: "NO",
          geometry: multi_polygon(square(lon: 10, lat: 60), square(lon: 15, lat: 69)))
      ]

      france = Country.find_by!(iso_code: "FR")
      assert_equal "France", france.name
      assert_equal [ square(lon: 2, lat: 48) ], rings_of(france)

      norway = Country.find_by!(iso_code: "NO")
      assert_equal [ square(lon: 10, lat: 60), square(lon: 15, lat: 69) ], rings_of(norway)
    end

    test "a territory without a valid code is skipped" do
      import [
        feature(name_en: "France", iso: "FR"),
        feature(name_en: "Somaliland", iso: "-99"),
        feature(name_en: "Nowhere", iso: ""),
        feature(name_en: "Taiwan", iso: "CN-TW")
      ]

      assert_equal [ "FR" ], Country.pluck(:iso_code)
    end

    test "when several territories share a code, the largest one is kept" do
      import [
        feature(name_en: "Ashmore and Cartier Islands", iso: "AU", geometry: polygon(square(lon: 123, lat: -12, size: 0.1))),
        feature(name_en: "Australia", iso: "AU", geometry: polygon(square(lon: 120, lat: -30, size: 10))),
        feature(name_en: "Indian Ocean Territories", iso: "AU", geometry: polygon(square(lon: 105, lat: -10, size: 0.5)))
      ]

      assert_equal [ "Australia" ], Country.where(iso_code: "AU").pluck(:name)
    end

    test "importing again creates no duplicate and updates name and boundaries by code" do
      import [ feature(name_en: "France", iso: "FR", geometry: polygon(square(lon: 2, lat: 48))) ]
      import [ feature(name_en: "French Republic", iso: "FR", geometry: polygon(square(lon: 3, lat: 47))) ]

      assert_equal 1, Country.count
      france = Country.find_by!(iso_code: "FR")
      assert_equal "French Republic", france.name
      assert_equal [ square(lon: 3, lat: 47) ], rings_of(france)
    end

    test "the import reports the imported count and the skipped territories with their reason" do
      report = import [
        feature(name_en: "France", iso: "FR"),
        feature(name_en: "Somaliland", iso: "-99"),
        feature(name_en: "Australia", iso: "AU", geometry: polygon(square(lon: 120, lat: -30, size: 10))),
        feature(name_en: "Ashmore and Cartier Islands", iso: "AU", geometry: polygon(square(lon: 123, lat: -12, size: 0.1)))
      ]

      assert_equal 2, report.imported
      assert_equal [
        { name: "Ashmore and Cartier Islands", reason: :duplicate_iso_code },
        { name: "Somaliland", reason: :invalid_iso_code }
      ], report.skipped.sort_by { |territory| territory[:name] }
    end

    private
      def import(features)
        Tempfile.create([ "countries", ".geojson" ]) do |file|
          file.write({ type: "FeatureCollection", features: features }.to_json)
          file.flush
          Importer.call(path: file.path)
        end
      end

      # Mimics Natural Earth: NAME is abbreviated and ISO_A2 is -99, as for France;
      # only NAME_EN and ISO_A2_EH hold the values to import.
      def feature(name_en:, iso:, geometry: polygon(square(lon: 2, lat: 48)))
        {
          type: "Feature",
          properties: { NAME: "#{name_en[0, 3]}.", NAME_EN: name_en, ISO_A2: "-99", ISO_A2_EH: iso },
          geometry: geometry
        }
      end

      # A closed square ring of named points, from (lon, lat) to (lon + size, lat + size).
      def square(lon:, lat:, size: 1)
        [
          { lon: lon, lat: lat },
          { lon: lon + size, lat: lat },
          { lon: lon + size, lat: lat + size },
          { lon: lon, lat: lat + size },
          { lon: lon, lat: lat }
        ]
      end

      def polygon(ring)
        { type: "Polygon", coordinates: [ positions(ring) ] }
      end

      def multi_polygon(*rings)
        { type: "MultiPolygon", coordinates: rings.map { |ring| [ positions(ring) ] } }
      end

      # GeoJSON positions are [longitude, latitude]: this is the only place where
      # the named lon/lat are turned into GeoJSON order.
      def positions(ring)
        ring.map { |point| [ point[:lon], point[:lat] ] }
      end

      # The exterior ring of each polygon of a country's boundaries, as named points.
      def rings_of(country)
        boundaries = Country.find(country.id).boundaries
        boundaries.num_geometries.times.map do |index|
          boundaries.geometry_n(index).exterior_ring.points.map { |point| { lon: point.longitude, lat: point.latitude } }
        end
      end
  end
end
