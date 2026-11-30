require "test_helper"

module Countries
  class DistanceTest < ActiveSupport::TestCase
    # One degree of longitude on the equator is about 111.3 km. PostGIS gives
    # 111,315 m on the spheroid (its default) and 111,191 m on a sphere: ±500 m
    # accepts both, and rejects a result in degrees (1.0) or in kilometres (111.3).
    ONE_DEGREE_ON_EQUATOR_METERS = 111_300
    DISTANCE_TOLERANCE_METERS = 500

    test "a country is 0 m from itself" do
      country("AA", lon: 0)

      assert_equal 0.0, Distance.call(from: "AA", to: [ "AA" ])
    end

    test "two countries that touch are 0 m apart" do
      country("AA", lon: 0)
      country("BB", lon: 1)

      assert_equal 0.0, Distance.call(from: "AA", to: [ "BB" ])
    end

    test "two separate countries are as far apart as their nearest borders, in meters" do
      country("AA", lon: 0)
      country("CC", lon: 2)

      distance = Distance.call(from: "AA", to: [ "CC" ])

      assert_kind_of Float, distance
      assert_in_delta ONE_DEGREE_ON_EQUATOR_METERS, distance, DISTANCE_TOLERANCE_METERS
    end

    test "with several target countries, the distance is to the nearest one" do
      country("AA", lon: 0)
      country("CC", lon: 2)
      country("DD", lon: 10)

      distance = Distance.call(from: "AA", to: [ "DD", "CC" ])

      assert_in_delta ONE_DEGREE_ON_EQUATOR_METERS, distance, DISTANCE_TOLERANCE_METERS
    end

    test "an unknown code raises RecordNotFound, and no target country raises ArgumentError" do
      country("AA", lon: 0)

      assert_raises(ActiveRecord::RecordNotFound) { Distance.call(from: "ZZ", to: [ "AA" ]) }
      assert_raises(ActiveRecord::RecordNotFound) { Distance.call(from: "AA", to: [ "ZZ" ]) }
      assert_raises(ActiveRecord::RecordNotFound) { Distance.call(from: "AA", to: [ "AA", "ZZ" ]) }
      assert_raises(ArgumentError) { Distance.call(from: "AA", to: []) }
    end

    private
      # A 1° square centered on the equator, from longitude lon to lon + 1.
      def country(iso_code, lon:)
        Country.create!(name: iso_code, iso_code:, boundaries: multi_polygon_wkt(square(lon:, lat: -0.5)))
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

      # WKT points are (x y) = (longitude latitude): this is the only place where
      # the named lon/lat are turned into WKT order.
      def multi_polygon_wkt(ring)
        "MULTIPOLYGON(((#{ring.map { |point| "#{point[:lon]} #{point[:lat]}" }.join(", ")})))"
      end
  end
end
