module Rounds
  # Scores one round from the player's guess.
  #
  # A correct guess (a country where the product is sold) earns the maximum.
  # A wrong guess earns a score that decays exponentially with the
  # border-to-border distance to the nearest correct country.
  class Scorer
    CORRECT_SCORE = 5000
    WRONG_GUESS_MAX_SCORE = 4000
    DECAY_DISTANCE_KM = 2000
    METERS_PER_KM = 1000.0

    def self.call(correct:, distance_meters: nil)
      new(correct:, distance_meters:).call
    end

    def initialize(correct:, distance_meters:)
      @correct = correct
      @distance_meters = distance_meters
    end

    def call
      validate!
      return CORRECT_SCORE if @correct

      distance_km = @distance_meters / METERS_PER_KM
      (WRONG_GUESS_MAX_SCORE * Math.exp(-distance_km / DECAY_DISTANCE_KM)).round
    end

    private
      def validate!
        unless @correct == true || @correct == false
          raise ArgumentError, "correct must be true or false, got #{@correct.inspect}"
        end

        if @distance_meters.nil?
          raise ArgumentError, "distance_meters is required for a wrong guess" unless @correct
        elsif !valid_distance?
          raise ArgumentError, "distance_meters must be a finite number >= 0, got #{@distance_meters.inspect}"
        end
      end

      def valid_distance?
        @distance_meters.is_a?(Numeric) && @distance_meters.finite? && @distance_meters >= 0
      end
  end
end
