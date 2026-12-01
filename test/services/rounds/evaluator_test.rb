require "test_helper"

module Rounds
  class EvaluatorTest < ActiveSupport::TestCase
    test "a guess among the answers is correct, 0 m away, and scores 5000" do
      create_equator_country("AA", lon: 0)
      create_equator_country("CC", lon: 2)

      result = Evaluator.call(guess: "AA", answers: [ "CC", "AA" ])

      assert_equal true, result.correct
      assert_equal 0.0, result.distance_meters
      assert_equal 5000, result.score
    end

    test "a guess that touches an answer is wrong, 0 m away, and scores 4000" do
      create_equator_country("AA", lon: 0)
      create_equator_country("BB", lon: 1)

      result = Evaluator.call(guess: "AA", answers: [ "BB" ])

      assert_equal false, result.correct
      assert_equal 0.0, result.distance_meters
      assert_equal 4000, result.score
    end

    test "a separate guess is wrong, about 111.3 km away, and scores what Rounds::Scorer gives for that distance" do
      create_equator_country("AA", lon: 0)
      create_equator_country("CC", lon: 2)

      result = Evaluator.call(guess: "AA", answers: [ "CC" ])

      assert_equal false, result.correct
      assert_in_delta ONE_DEGREE_ON_EQUATOR_METERS, result.distance_meters, DISTANCE_TOLERANCE_METERS
      assert_equal Scorer.call(correct: false, distance_meters: result.distance_meters), result.score
    end
  end
end
