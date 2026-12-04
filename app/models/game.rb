# A game of Game::ROUNDS rounds, kept in the session (no database): the products
# drawn at the start, and the rounds already guessed, in order. Immutable: playing
# a round returns a new game.
class Game
  ROUNDS = 5

  Round = Data.define(:guess, :distance_meters, :score)

  attr_reader :product_ids, :rounds

  def self.from_session(hash)
    return if hash.blank?

    rounds = hash.fetch("rounds").map do |round|
      Round.new(guess: round.fetch("guess"), distance_meters: round.fetch("distance_meters"), score: round.fetch("score"))
    end
    new(product_ids: hash.fetch("product_ids"), rounds:)
  end

  def initialize(product_ids:, rounds: [])
    @product_ids = product_ids.freeze
    @rounds = rounds.freeze
  end

  # JSON-friendly, for the cookie session.
  def to_session
    { "product_ids" => product_ids, "rounds" => rounds.map { |round| round.to_h.transform_keys(&:to_s) } }
  end

  # 1 to ROUNDS, or nil once every round is guessed.
  def current_position
    rounds.size + 1 unless finished?
  end

  def current_product_id
    product_ids[rounds.size] unless finished?
  end

  def finished?
    rounds.size >= ROUNDS
  end

  def total_score
    rounds.sum(&:score)
  end

  def with_round(round)
    self.class.new(product_ids:, rounds: rounds + [ round ])
  end
end
