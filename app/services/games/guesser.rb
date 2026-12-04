module Games
  # Plays the current round of a game: the guess is evaluated against the countries
  # of sale of the round's product. Returns [the game with this round, the result],
  # or nil when position is not the current round (a round already guessed, a stale
  # page, a finished game): nothing changes then. Reads only.
  class Guesser
    def self.call(game:, position:, guess:)
      new(game:, position:, guess:).call
    end

    def initialize(game:, position:, guess:)
      @game = game
      @position = position
      @guess = guess
    end

    def call
      return if @game.current_position.nil? || @position != @game.current_position

      answers = Product.find(@game.current_product_id).countries.pluck(:iso_code)
      result = Rounds::Evaluator.call(guess: @guess, answers:)
      round = Game::Round.new(guess: @guess, distance_meters: result.distance_meters, score: result.score)
      [ @game.with_round(round), result ]
    end
  end
end
