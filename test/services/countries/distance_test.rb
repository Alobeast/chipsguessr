require "test_helper"

module Countries
  class DistanceTest < ActiveSupport::TestCase
    test "a country is 0 m from itself" do
      create_equator_country("AA", lon: 0)

      assert_equal 0.0, Distance.call(from: "AA", to: [ "AA" ])
    end

    test "two countries that touch are 0 m apart" do
      create_equator_country("AA", lon: 0)
      create_equator_country("BB", lon: 1)

      assert_equal 0.0, Distance.call(from: "AA", to: [ "BB" ])
    end

    test "two separate countries are as far apart as their nearest borders, in meters" do
      create_equator_country("AA", lon: 0)
      create_equator_country("CC", lon: 2)

      distance = Distance.call(from: "AA", to: [ "CC" ])

      assert_kind_of Float, distance
      assert_in_delta ONE_DEGREE_ON_EQUATOR_METERS, distance, DISTANCE_TOLERANCE_METERS
    end

    test "with several target countries, the distance is to the nearest one" do
      create_equator_country("AA", lon: 0)
      create_equator_country("CC", lon: 2)
      create_equator_country("DD", lon: 10)

      distance = Distance.call(from: "AA", to: [ "DD", "CC" ])

      assert_in_delta ONE_DEGREE_ON_EQUATOR_METERS, distance, DISTANCE_TOLERANCE_METERS
    end

    test "an unknown code raises RecordNotFound, and no target country raises ArgumentError" do
      create_equator_country("AA", lon: 0)

      assert_raises(ActiveRecord::RecordNotFound) { Distance.call(from: "ZZ", to: [ "AA" ]) }
      assert_raises(ActiveRecord::RecordNotFound) { Distance.call(from: "AA", to: [ "ZZ" ]) }
      assert_raises(ActiveRecord::RecordNotFound) { Distance.call(from: "AA", to: [ "AA", "ZZ" ]) }
      assert_raises(ArgumentError) { Distance.call(from: "AA", to: []) }
    end
  end
end
