require "test_helper"

module Games
  class GuesserTest < ActiveSupport::TestCase
    setup do
      create_equator_country("AA", lon: 0, name: "Alpha")
      charlie = create_equator_country("CC", lon: 2, name: "Charlie")
      @product_ids = 5.times.map { |index| create_product(code: "P#{index}", countries: [ charlie ]).id }
    end

    test "a guess on the current round stores its guess, distance and score in the game, not in the database" do
      game = Game.new(product_ids: @product_ids)
      expected = Rounds::Evaluator.call(guess: "AA", answers: [ "CC" ])

      played, result = assert_no_difference(-> { database_row_count }) do
        Guesser.call(game:, position: 1, guess: "AA")
      end

      assert_equal expected, result
      assert_equal [ Game::Round.new(guess: "AA", distance_meters: expected.distance_meters, score: expected.score) ],
        played.rounds
      assert_equal 2, played.current_position
      assert_empty game.rounds, "the original game is left unchanged"
    end

    test "a guess on a round already guessed changes nothing" do
      game, _result = Guesser.call(game: Game.new(product_ids: @product_ids), position: 1, guess: "AA")

      assert_nil Guesser.call(game:, position: 1, guess: "CC")
      assert_equal [ "AA" ], game.rounds.map(&:guess)
    end

    test "a guess on a finished game changes nothing" do
      rounds = 5.times.map { Game::Round.new(guess: "CC", distance_meters: 0.0, score: 5000) }
      game = Game.new(product_ids: @product_ids, rounds:)

      assert_nil Guesser.call(game:, position: 5, guess: "AA")
      assert_nil Guesser.call(game:, position: 6, guess: "AA")
    end
  end
end
