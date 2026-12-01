module Rounds
  # Evaluates one round: is the guessed country one of the answers, how far is it
  # from the nearest answer, and what does it score.
  class Evaluator
    Result = Data.define(:correct, :distance_meters, :score)

    def self.call(guess:, answers:)
      new(guess:, answers:).call
    end

    def initialize(guess:, answers:)
      @guess = guess
      @answers = answers
    end

    def call
      correct = @answers.include?(@guess)
      distance_meters = Countries::Distance.call(from: @guess, to: @answers)

      Result.new(correct:, distance_meters:, score: Scorer.call(correct:, distance_meters:))
    end
  end
end
