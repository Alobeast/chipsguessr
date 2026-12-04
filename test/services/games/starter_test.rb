require "test_helper"

module Games
  class StarterTest < ActiveSupport::TestCase
    test "a game starts with 5 different playable products and writes nothing" do
      france = create_equator_country("FR", lon: 0)
      playable = 6.times.map { |index| create_product(code: "P#{index}", countries: [ france ]) }
      not_playable = create_product(code: "JP", gs1_iso_codes: %w[JP], countries: [ france ])

      game = assert_no_difference(-> { database_row_count }) { Starter.call }

      assert_equal 5, game.product_ids.uniq.size
      assert_empty game.product_ids - playable.map(&:id)
      assert_not_includes game.product_ids, not_playable.id
      assert_empty game.rounds
    end

    test "with fewer than 5 playable products, no game starts" do
      france = create_equator_country("FR", lon: 0)
      4.times { |index| create_product(code: "P#{index}", countries: [ france ]) }

      assert_nil Starter.call
    end
  end
end
