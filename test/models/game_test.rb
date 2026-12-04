require "test_helper"

class GameTest < ActiveSupport::TestCase
  test "a game round-trips through its session hash, which holds only JSON values" do
    game = Game.new(product_ids: [ 11, 12, 13, 14, 15 ],
      rounds: [ Game::Round.new(guess: "FR", distance_meters: 0.0, score: 5000) ])

    session_hash = JSON.parse(game.to_session.to_json)
    restored = Game.from_session(session_hash)

    assert_equal game.to_session, session_hash
    assert_equal [ 11, 12, 13, 14, 15 ], restored.product_ids
    assert_equal game.rounds, restored.rounds
  end

  test "from no session there is no game" do
    assert_nil Game.from_session(nil)
  end

  test "the current position follows the guessed rounds; the game is finished after 5" do
    assert_equal 1, game_with_scores([]).current_position
    assert_equal 3, game_with_scores([ 5000, 1200 ]).current_position

    finished = game_with_scores([ 5000, 1200, 0, 300, 4000 ])
    assert_nil finished.current_position
    assert finished.finished?
    assert_not game_with_scores([ 5000 ]).finished?
  end

  test "the total score adds up the rounds" do
    assert_equal 6200, game_with_scores([ 5000, 1200 ]).total_score
    assert_equal 0, game_with_scores([]).total_score
  end

  private
    def game_with_scores(scores)
      rounds = scores.map { |score| Game::Round.new(guess: "FR", distance_meters: 0.0, score:) }
      Game.new(product_ids: [ 1, 2, 3, 4, 5 ], rounds:)
    end
end
