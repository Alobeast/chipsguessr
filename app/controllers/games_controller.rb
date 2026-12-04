# One game per browser, kept in the session (the database is only read). A user
# action never creates data: POST /game replaces the game in the session at any time.
class GamesController < ApplicationController
  SESSION_KEY = :game

  def show
    @game = current_game

    if @game.nil?
      @enough_products = Games::Starter.enough_products?
    elsif @game.finished?
      @products = Product.where(id: @game.product_ids).index_by(&:id)
      @countries = Country.where(iso_code: @game.rounds.map(&:guess)).index_by(&:iso_code)
    else
      @product = Product.find(@game.current_product_id)
    end
  end

  def create
    game = Games::Starter.call
    game ? store(game) : session.delete(SESSION_KEY)
    redirect_to root_path, status: :see_other
  end

  # Plays the round the page shows, if it is still the current one. Otherwise (a round
  # already guessed, a stale page in another tab, no game) nothing changes, and the
  # page is sent back to the current state of the game.
  def guess
    @guess = Country.find_by!(iso_code: params.require(:guess))
    played = current_game && Games::Guesser.call(game: current_game, position: params[:position].to_i, guess: @guess.iso_code)
    return redirect_to(root_path, status: :see_other) unless played

    @game, @result = played
    store(@game)
    @product = Product.find(@game.product_ids[@game.rounds.size - 1])
    @next_product = Product.find(@game.current_product_id) unless @game.finished?
    # How far off a wrong guess was, drawn on the map (nil for 0 km).
    @line = Countries::ShortestLine.call(from: @guess.iso_code, to: @product.countries.pluck(:iso_code)) unless @result.correct
  end

  private
    def current_game
      @current_game ||= Game.from_session(session[SESSION_KEY])
    end

    def store(game)
      session[SESSION_KEY] = game.to_session
    end
end
