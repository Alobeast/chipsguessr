require "test_helper"

class CountriesControllerTest < ActionDispatch::IntegrationTest
  test "GET /countries.geojson returns a GeoJSON FeatureCollection with one feature per country" do
    create_alpha_and_bravo
    collection = get_countries_geojson

    assert_equal "application/geo+json", response.media_type
    assert_equal "FeatureCollection", collection["type"]
    assert_equal [ "Feature" ], collection["features"].map { |feature| feature["type"] }.uniq
    assert_equal [ "AA", "BB" ], collection["features"].map { |feature| feature.dig("properties", "iso_code") }.sort
  end

  test "each feature has iso_code and name as properties, and nothing else" do
    create_alpha_and_bravo
    collection = get_countries_geojson

    assert_equal [ { "iso_code" => "AA", "name" => "Alpha" }, { "iso_code" => "BB", "name" => "Bravo" } ],
      collection["features"].map { |feature| feature["properties"] }.sort_by { |properties| properties["iso_code"] }
  end

  test "the response can be cached publicly" do
    create_alpha_and_bravo
    get_countries_geojson

    assert_includes response.headers["Cache-Control"].to_s.split(/,\s*/), "public"
  end

  test "with no countries, the collection has an empty features list" do
    collection = get_countries_geojson

    assert_equal "FeatureCollection", collection["type"]
    assert_equal [], collection["features"]
  end

  test "Antarctica (AQ) is left out of the map, but stays in the database" do
    create_equator_country("AA", lon: 0, name: "Alpha")
    create_equator_country("AQ", lon: 2, name: "Antarctica")

    collection = get_countries_geojson

    assert_equal [ "AA" ], collection["features"].map { |feature| feature.dig("properties", "iso_code") }
    assert Country.exists?(iso_code: "AQ")
  end

  private
    def create_alpha_and_bravo
      create_equator_country("AA", lon: 0, name: "Alpha")
      create_equator_country("BB", lon: 2, name: "Bravo")
    end

    def get_countries_geojson
      get "/countries.geojson"
      assert_response :ok
      JSON.parse(response.body)
    end
end
