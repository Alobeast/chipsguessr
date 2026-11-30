module Countries
  # Border-to-border distance, in meters, from one country to the nearest of
  # several others. Knows nothing about the game rules.
  class Distance
    # One query: the distance to the nearest target, and how many targets were found.
    # If `from` is unknown there is no row to join, so no target is found either.
    SQL = <<~SQL.freeze
      SELECT MIN(ST_Distance(origin.boundaries, target.boundaries)) AS distance,
             COUNT(DISTINCT target.iso_code) AS found_targets
      FROM countries origin
      JOIN countries target ON target.iso_code IN (?)
      WHERE origin.iso_code = ?
    SQL

    def self.call(from:, to:)
      new(from:, to:).call
    end

    def initialize(from:, to:)
      @from = from
      @to = to.uniq
    end

    def call
      raise ArgumentError, "to must list at least one country" if @to.empty?

      row = Country.connection.select_one(ActiveRecord::Base.sanitize_sql_array([ SQL, @to, @from ]))
      unless row["found_targets"] == @to.size
        raise ActiveRecord::RecordNotFound, "unknown country code in from: #{@from.inspect}, to: #{@to.inspect}"
      end

      row["distance"]
    end
  end
end
