# Geometry helpers shared by the tests. Points are named { lon:, lat: } hashes:
# only multi_polygon_wkt and positions turn them into (longitude latitude) order.
module GeometryHelpers
  # One degree of longitude on the equator is about 111.3 km. PostGIS gives
  # 111,315 m on the spheroid (its default) and 111,191 m on a sphere: ±500 m
  # accepts both, and rejects a result in degrees (1.0) or in kilometres (111.3).
  ONE_DEGREE_ON_EQUATOR_METERS = 111_300
  DISTANCE_TOLERANCE_METERS = 500

  private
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

    # A Country whose boundaries are a 1° square centered on the equator,
    # from longitude lon to lon + 1. The name defaults to the code.
    def create_equator_country(iso_code, lon:, name: iso_code)
      Country.create!(name:, iso_code:, boundaries: multi_polygon_wkt(square(lon:, lat: -0.5)))
    end
end
