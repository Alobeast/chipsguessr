require "test_helper"

module Countries
  class ShortestLineTest < ActiveSupport::TestCase
    test "the line joins the nearest borders of the guessed country and the closest country of sale" do
      create_equator_country("AA", lon: 0)  # from lon 0 to 1
      create_equator_country("CC", lon: 2)  # from lon 2 to 3: the closest
      create_equator_country("DD", lon: 10)

      line = ShortestLine.call(from: "AA", to: [ "DD", "CC" ])

      assert_in_delta 1, line.guess[:lon], 0.01
      assert_in_delta 2, line.sale[:lon], 0.01
      assert_includes(-0.5..0.5, line.guess[:lat])
      assert_in_delta Distance.call(from: "AA", to: [ "DD", "CC" ]), line.distance_meters, DISTANCE_TOLERANCE_METERS
    end

    test "touching countries, or the same country, give no line" do
      create_equator_country("AA", lon: 0)
      create_equator_country("BB", lon: 1)

      assert_nil ShortestLine.call(from: "AA", to: [ "BB" ])
      assert_nil ShortestLine.call(from: "AA", to: [ "AA" ])
    end

    test "a line that crosses the antimeridian takes the short way, in two segments" do
      create_equator_country("AA", lon: 178)  # from 178 to 179
      create_equator_country("BB", lon: -179) # from -179 to -178: 2° away across 180

      line = ShortestLine.call(from: "AA", to: [ "BB" ])

      assert_in_delta 2 * ONE_DEGREE_ON_EQUATOR_METERS, line.distance_meters, DISTANCE_TOLERANCE_METERS
      assert_equal 2, line.segments.size
      assert_equal [ 180.0, -180.0 ], [ line.segments.first.last[1], line.segments.last.first[1] ]
    end

    test "segments: one for a normal line, two meeting at the antimeridian otherwise" do
      normal = ShortestLine::Line.new(guess: { lat: 10.0, lon: 0.0 }, sale: { lat: 20.0, lon: 30.0 }, distance_meters: 1.0)
      across = ShortestLine::Line.new(guess: { lat: 40.0, lon: 140.0 }, sale: { lat: 55.0, lon: -160.0 }, distance_meters: 1.0)

      assert_equal [ [ [ 10.0, 0.0 ], [ 20.0, 30.0 ] ] ], normal.segments
      assert_equal [ [ [ 40.0, 140.0 ], [ 50.0, 180.0 ] ], [ [ 50.0, -180.0 ], [ 55.0, -160.0 ] ] ], across.segments
    end
  end
end
