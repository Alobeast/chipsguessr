require "test_helper"

class SandboxControllerTest < ActionDispatch::IntegrationTest
  test "GET / asks to find a country of the database, with the map and the country code in the form" do
    create_equator_country("AA", lon: 0, name: "Alpha")
    create_equator_country("BB", lon: 2, name: "Bravo")

    get "/"

    assert_response :ok
    name = response.body[/Find: (Alpha|Bravo)/, 1]
    assert name, "expected Find: Alpha or Find: Bravo"
    assert_select "#map[data-controller=map][data-map-url-value=?]", "/countries.geojson"
    assert_select "form[action=?][method=post]", "/sandbox/guess" do
      assert_select "input[type=hidden][name=answer][value=?]", { "Alpha" => "AA", "Bravo" => "BB" }.fetch(name)
      assert_select "input[type=hidden][name=guess]"
    end
    assert_select "#result"
  end

  test "GET / without any country says there are no countries yet" do
    get "/"

    assert_response :ok
    assert_includes response.body, "No countries yet"
  end

  test "a wrong guess shows the guessed country, Wrong, the distance in rounded km and the score" do
    create_equator_country("AA", lon: 0, name: "Alpha")
    create_equator_country("CC", lon: 2, name: "Charlie")
    expected = Rounds::Evaluator.call(guess: "AA", answers: [ "CC" ])

    post "/sandbox/guess", params: { guess: "AA", answer: "CC" }, as: :turbo_stream

    assert_turbo_stream action: "update", target: "result" do
      assert_select "template", text: /\bAlpha\b/
      assert_select "template", text: /\bWrong\b/
      assert_select "template", text: /\b#{(expected.distance_meters / 1000).round} km\b/
      assert_select "template", text: /\bScore: #{expected.score}\b/
    end
  end

  test "a correct guess shows Correct! and 5000" do
    create_equator_country("AA", lon: 0, name: "Alpha")

    post "/sandbox/guess", params: { guess: "AA", answer: "AA" }, as: :turbo_stream

    assert_turbo_stream action: "update", target: "result" do
      assert_select "template", text: /Correct!/
      assert_select "template", text: /\bScore: 5000\b/
    end
  end
end
