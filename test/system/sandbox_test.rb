require "application_system_test_case"

class SandboxTest < ApplicationSystemTestCase
  test "clicking the country to find shows Correct! and 5000" do
    create_equator_country("AA", lon: 0, name: "Alpha")

    visit "/"
    find("[data-iso-code='AA']").click

    assert_text "Correct!"
    assert_text "5000"
  end
end
