class SandboxController < ApplicationController
  def show
    @product = Product.sold_in_few_countries.order(Arel.sql("RANDOM()")).first
  end

  # The answer is read on the server, from the product's countries: the page never holds it.
  def guess
    @product = Product.find(params.require(:product_id))
    @guess = Country.find_by!(iso_code: params.require(:guess))
    @result = Rounds::Evaluator.call(guess: @guess.iso_code, answers: @product.countries.pluck(:iso_code))
  end
end
