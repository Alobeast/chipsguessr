require "test_helper"

class PostgisTest < ActiveSupport::TestCase
  WGS84 = 4326

  PARIS = { lat: 48.8566, lon: 2.3522 }.freeze
  AMSTERDAM = { lat: 52.3676, lon: 4.9041 }.freeze

  PARIS_AMSTERDAM_METERS = 430_000
  DISTANCE_TOLERANCE_METERS = 5_000

  # Asymmetric on purpose: swapping lat and lon moves each point to the other side.
  RECTANGLE = { lat_min: 40, lat_max: 50, lon_min: 0, lon_max: 10 }.freeze

  test "PostGIS is installed and reports its version" do
    assert_match(/\A\d+\.\d+/, select_value("SELECT postgis_version()"))
  end

  test "the geography distance from Paris to Amsterdam is about 430 km" do
    distance = select_value(<<~SQL)
      SELECT ST_Distance(#{point_sql(**PARIS)}::geography, #{point_sql(**AMSTERDAM)}::geography)
    SQL

    assert_in_delta PARIS_AMSTERDAM_METERS, distance, DISTANCE_TOLERANCE_METERS
  end

  test "a point inside the rectangle is contained in it" do
    assert_equal true, contained_in_rectangle?(lat: 45, lon: 5)
  end

  test "a point outside the rectangle is not contained in it" do
    assert_equal false, contained_in_rectangle?(lat: 5, lon: 45)
  end

  private
    # PostGIS points are (x, y) = (longitude, latitude): this is the only place
    # where the named lat/lon are turned into PostGIS order.
    def point_sql(lat:, lon:)
      sanitize("ST_SetSRID(ST_MakePoint(?, ?), ?)", lon, lat, WGS84)
    end

    # ST_MakeEnvelope takes (xmin, ymin, xmax, ymax) = (lon_min, lat_min, lon_max, lat_max).
    def rectangle_sql(lat_min:, lat_max:, lon_min:, lon_max:)
      sanitize("ST_MakeEnvelope(?, ?, ?, ?, ?)", lon_min, lat_min, lon_max, lat_max, WGS84)
    end

    def contained_in_rectangle?(lat:, lon:)
      select_value("SELECT ST_Contains(#{rectangle_sql(**RECTANGLE)}, #{point_sql(lat:, lon:)})")
    end

    def sanitize(sql, *values)
      ActiveRecord::Base.sanitize_sql_array([ sql, *values ])
    end

    def select_value(sql)
      ActiveRecord::Base.connection.select_value(sql)
    end
end
