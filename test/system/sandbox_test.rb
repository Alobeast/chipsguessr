require "application_system_test_case"

class SandboxTest < ApplicationSystemTestCase
  test "clicking a country where the chips are sold shows Correct! and 5000" do
    alpha = create_equator_country("AA", lon: 0, name: "Alpha")
    # A local image, so the browser fetches nothing from the internet.
    create_product(code: "0001", countries: [ alpha ], image_url: "/icon.png")

    visit "/"
    assert_selector "img[alt='Chips packet'][src$='/icon.png']"
    find("[data-iso-code='AA']").click

    assert_text "Correct!"
    assert_text "5000"
    assert_text "Chips 0001"
  end

  test "after a guess, the countries of sale are revealed on the map and a second click changes nothing" do
    alpha = create_equator_country("AA", lon: 0, name: "Alpha")
    create_equator_country("BB", lon: 2, name: "Bravo")
    create_product(code: "0001", countries: [ alpha ], image_url: "/icon.png")

    visit "/"
    find("[data-iso-code='BB']").click

    assert_text "Wrong"
    assert_selector "[data-iso-code='AA'].sold-in"
    assert_selector "[data-iso-code='BB'].guessed"

    find("[data-iso-code='AA']").click

    assert_no_text "Correct!"
    assert_text "Bravo"
  end
end
