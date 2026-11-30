require "test_helper"

module Rounds
  class ScorerTest < ActiveSupport::TestCase
    MAX_SCORE = 5000

    # Expected scores for a wrong guess: round(4000 * e^(-km / 2000)).
    WRONG_GUESS_SCORES = {
      0 => 4000,
      33_000 => 3935,
      500_000 => 3115,
      1_000_000 => 2426,
      2_000_000 => 1472,
      5_000_000 => 328,
      10_000_000 => 27
    }.freeze

    # Increasing distances, in meters, from a neighbour to the other side of the planet.
    DISTANCE_SERIES = [
      0, 1, 1_000, 33_000, 100_000, 250_000, 500_000, 750_000, 1_000_000,
      1_500_000, 2_000_000, 3_000_000, 5_000_000, 7_500_000, 10_000_000,
      15_000_000, 20_000_000, 40_000_000
    ].freeze

    # Rule 1: a correct guess is worth the maximum score.

    test "a correct guess scores 5000 when no distance is given" do
      assert_equal 5000, Scorer.call(correct: true)
      assert_equal 5000, Scorer.call(correct: true, distance_meters: nil)
    end

    test "a correct guess scores 5000 whatever the distance" do
      [ 0, 500_000, 10_000_000 ].each do |distance|
        assert_equal 5000, Scorer.call(correct: true, distance_meters: distance),
          "distance: #{distance} m"
      end
    end

    # Rule 2: a wrong guess decays exponentially with the distance.

    test "a wrong guess scores round(4000 * e^(-km / 2000))" do
      WRONG_GUESS_SCORES.each do |distance, expected|
        assert_equal expected, Scorer.call(correct: false, distance_meters: distance),
          "distance: #{distance} m"
      end
    end

    test "a wrong guess in a neighbouring country scores 4000" do
      assert_equal 4000, Scorer.call(correct: false, distance_meters: 0)
    end

    test "a wrong guess accepts a float distance" do
      assert_equal 3115, Scorer.call(correct: false, distance_meters: 500_000.0)
    end

    # Rule 3: the score is always an Integer.

    test "the score is an Integer for a correct guess" do
      assert_kind_of Integer, Scorer.call(correct: true)
    end

    test "the score is an Integer for a wrong guess, even with a float distance" do
      [ 0, 33_333, 1_234_567.89 ].each do |distance|
        assert_kind_of Integer, Scorer.call(correct: false, distance_meters: distance),
          "distance: #{distance} m"
      end
    end

    # Rule 4: getting closer never lowers the score.

    test "a wrong guess never scores less when the distance decreases" do
      scores = DISTANCE_SERIES.map { |distance| Scorer.call(correct: false, distance_meters: distance) }

      DISTANCE_SERIES.zip(scores).each_cons(2) do |(near, near_score), (far, far_score)|
        assert_operator near_score, :>=, far_score,
          "#{near} m scored #{near_score}, #{far} m scored #{far_score}"
      end
    end

    # Rule 5: the score stays between 0 and 5000, with no floor.

    test "the score always stays between 0 and 5000" do
      DISTANCE_SERIES.each do |distance|
        [ true, false ].each do |correct|
          score = Scorer.call(correct: correct, distance_meters: distance)
          assert_includes 0..MAX_SCORE, score, "correct: #{correct}, distance: #{distance} m"
        end
      end
    end

    test "a very distant wrong guess scores 0, there is no floor" do
      assert_equal 0, Scorer.call(correct: false, distance_meters: 40_000_000)
    end

    # Rule 6: invalid arguments raise ArgumentError.

    test "raises ArgumentError when correct is not a boolean" do
      [ nil, "yes", "true", 1, 0 ].each do |correct|
        assert_raises(ArgumentError, "correct: #{correct.inspect}") do
          Scorer.call(correct: correct, distance_meters: 0)
        end
      end
    end

    test "raises ArgumentError for a wrong guess without a distance" do
      assert_raises(ArgumentError) { Scorer.call(correct: false) }
      assert_raises(ArgumentError) { Scorer.call(correct: false, distance_meters: nil) }
    end

    test "raises ArgumentError for a wrong guess with a negative distance" do
      assert_raises(ArgumentError) { Scorer.call(correct: false, distance_meters: -1) }
      assert_raises(ArgumentError) { Scorer.call(correct: false, distance_meters: -0.5) }
    end

    test "raises ArgumentError for a wrong guess with a distance that is not a number" do
      [ "500000", "far", [ 500_000 ], {} ].each do |distance|
        assert_raises(ArgumentError, "distance: #{distance.inspect}") do
          Scorer.call(correct: false, distance_meters: distance)
        end
      end
    end

    test "raises ArgumentError for a wrong guess with a distance that is not finite" do
      [ Float::NAN, Float::INFINITY ].each do |distance|
        assert_raises(ArgumentError, "distance: #{distance}") do
          Scorer.call(correct: false, distance_meters: distance)
        end
      end
    end

    test "raises ArgumentError for a correct guess with an invalid distance" do
      [ -1, "far", Float::NAN, Float::INFINITY ].each do |distance|
        assert_raises(ArgumentError, "distance: #{distance.inspect}") do
          Scorer.call(correct: true, distance_meters: distance)
        end
      end
    end
  end
end
