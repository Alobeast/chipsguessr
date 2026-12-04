module Games
  # Starts a game of Game::ROUNDS different playable products, drawn at random.
  # Reads only: the game lives in the session. Returns nil when there are not
  # enough playable products.
  class Starter
    def self.call
      product_ids = Product.playable.order(Arel.sql("RANDOM()")).limit(Game::ROUNDS).ids
      Game.new(product_ids:) if product_ids.size == Game::ROUNDS
    end

    def self.enough_products?
      Product.playable.limit(Game::ROUNDS).count(:all) == Game::ROUNDS
    end
  end
end
