module Countries
  # The shortest line from one country to the nearest of several others: its two
  # ends, on their borders, are the pair of points Countries::Distance measures.
  # Returns nil when the countries touch (0 m: nothing to draw).
  class ShortestLine
    # A point is { lat:, lon: }, in degrees.
    Line = Data.define(:guess, :sale, :distance_meters) do
      # [[lat, lon], [lat, lon]] segments for the map. A line crossing the antimeridian
      # takes the short way: it is cut in two segments that meet at 180° and -180°,
      # at the latitude interpolated along the line.
      def segments
        from = [ guess[:lat], guess[:lon] ]
        to = [ sale[:lat], sale[:lon] ]
        return [ [ from, to ] ] if (to[1] - from[1]).abs <= HALF_TURN

        side = from[1].positive? ? HALF_TURN : -HALF_TURN
        unwrapped_to_lon = to[1] + 2 * side
        ratio = (side - from[1]) / (unwrapped_to_lon - from[1])
        lat = from[0] + ratio * (to[0] - from[0])
        [ [ from, [ lat, side ] ], [ [ lat, -side ], to ] ]
      end
    end

    HALF_TURN = 180.0

    # The nearest target is the one Countries::Distance measures to.
    SQL = <<~SQL.freeze
      SELECT ST_Y(ST_StartPoint(line)) AS guess_lat, ST_X(ST_StartPoint(line)) AS guess_lon,
             ST_Y(ST_EndPoint(line)) AS sale_lat, ST_X(ST_EndPoint(line)) AS sale_lon,
             ST_Length(line::geography) AS length
      FROM (
        SELECT ST_ShortestLine(origin.boundaries, target.boundaries)::geometry AS line
        FROM countries origin
        JOIN countries target ON target.iso_code IN (?)
        WHERE origin.iso_code = ?
        ORDER BY ST_Distance(origin.boundaries, target.boundaries)
        LIMIT 1
      ) nearest
    SQL

    def self.call(from:, to:)
      row = Country.connection.select_one(ActiveRecord::Base.sanitize_sql_array([ SQL, to.uniq, from ]))
      return if row.nil? || row["length"].zero?

      Line.new(
        guess: { lat: row["guess_lat"], lon: row["guess_lon"] },
        sale: { lat: row["sale_lat"], lon: row["sale_lon"] },
        distance_meters: row["length"]
      )
    end
  end
end
