require "application_system_test_case"

class GameTest < ApplicationSystemTestCase
  setup do
    # Five playable products, each sold in its own country, with local photos
    # (the browser fetches nothing from the internet) that identify them.
    %w[QA QB QC QD QE].each.with_index(1) do |iso_code, index|
      country = create_equator_country(iso_code, lon: index * 2, name: "Country #{iso_code}")
      create_product(code: "P#{index}", countries: [ country ], image_url: "/icon.png?product=#{index}")
    end
  end

  test "playing a full game: five correct clicks, then the summary and Play again" do
    visit "/"
    click_on "Play"

    1.upto(5) do |position|
      assert_text "Round #{position} / 5"
      find("[data-iso-code='#{country_of(current_product)}']").click

      assert_text "Correct!"
      assert_selector "#total", text: "Total: #{position * 5000}"
      click_on(position < 5 ? "Next round" : "See the summary")
    end

    assert_selector "#total", text: "Total: 25000"
    assert_selector "img[alt='Chips packet']", count: 5
    click_on "Play again"
    assert_text "Round 1 / 5"
    assert_selector "#total", text: "Total: 0"
  end

  test "after a guess, the countries of sale are revealed on the map and a second click changes nothing" do
    visit "/"
    click_on "Play"
    answer = country_of(current_product)
    wrong = (%w[QA QB QC QD QE] - [ answer ]).first

    find("[data-iso-code='#{wrong}']").click

    assert_text "Wrong"
    assert_selector "[data-iso-code='#{answer}'].sold-in"
    assert_selector "[data-iso-code='#{wrong}'].guessed"

    find("[data-iso-code='#{answer}']").click

    assert_no_text "Correct!"
    assert_text "Round 1 / 5"
  end

  private
    # The product of the round on the page, found from its photo.
    def current_product
      Product.find_by!(image_url: URI(find("img[alt='Chips packet']")[:src]).request_uri)
    end

    def country_of(product)
      product.countries.sole.iso_code
    end
end
