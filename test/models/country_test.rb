require "test_helper"

class CountryTest < ActiveSupport::TestCase
  WGS84 = 4326

  # A square from lon 2 to 3 and lat 48 to 49, closed. No vertex has lon == lat,
  # so swapping them changes every point.
  RING = [
    { lon: 2, lat: 48 },
    { lon: 3, lat: 48 },
    { lon: 3, lat: 49 },
    { lon: 2, lat: 49 },
    { lon: 2, lat: 48 }
  ].freeze

  test "a country needs a name, an iso_code and boundaries" do
    assert_predicate Country.new(**valid_attributes), :valid?

    %i[name iso_code boundaries].each do |attribute|
      country = Country.new(**valid_attributes.except(attribute))

      assert_predicate country, :invalid?, "without #{attribute}"
      assert_includes country.errors.attribute_names, attribute
    end
  end

  test "iso_code is normalized and must be exactly 2 letters" do
    assert_equal "FR", Country.new(iso_code: " fr ").iso_code

    country = Country.new(**valid_attributes, iso_code: "FRA")
    assert_predicate country, :invalid?
    assert_includes country.errors.attribute_names, :iso_code
  end

  test "two countries cannot share an iso_code" do
    Country.create!(**valid_attributes)
    duplicate = Country.new(**valid_attributes, name: "Another France")

    assert_predicate duplicate, :invalid?
    assert_includes duplicate.errors.attribute_names, :iso_code
  end

  test "saved boundaries are read back unchanged, in lon/lat order, with SRID 4326" do
    country = Country.create!(**valid_attributes)
    boundaries = Country.find(country.id).boundaries

    assert_equal WGS84, boundaries.srid
    assert_equal 1, boundaries.num_geometries
    points = boundaries.geometry_n(0).exterior_ring.points
    assert_equal RING, points.map { |point| { lon: point.longitude, lat: point.latitude } }
  end

  private
    def valid_attributes
      { name: "France", iso_code: "FR", boundaries: multi_polygon_wkt(RING) }
    end

    # WKT points are (x y) = (longitude latitude): this is the only place where
    # the named lon/lat are turned into WKT order.
    def multi_polygon_wkt(ring)
      "MULTIPOLYGON(((#{ring.map { |point| "#{point[:lon]} #{point[:lat]}" }.join(", ")})))"
    end
end
