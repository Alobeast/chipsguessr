class SandboxController < ApplicationController
  def show
    @target = Country.order(Arel.sql("RANDOM()")).first
  end

  def guess
    @guess = Country.find_by!(iso_code: params.require(:guess))
    @result = Rounds::Evaluator.call(guess: @guess.iso_code, answers: [ params.require(:answer) ])
  end
end
