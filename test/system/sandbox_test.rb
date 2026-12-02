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
end
