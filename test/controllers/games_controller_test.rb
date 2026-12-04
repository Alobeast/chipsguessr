require "test_helper"

class GamesControllerTest < ActionDispatch::IntegrationTest
  PHOTO_CREDIT = "Photo: Open Food Facts contributors, CC BY-SA 3.0"
  PHOTO_LICENSE_URL = "https://creativecommons.org/licenses/by-sa/3.0/"
  PRODUCT_PAGE_URL = "https://world.openfoodfacts.org/product/"
  # The countries of sale use Q codes, which appear nowhere else in a page.
  SALE_ISO_CODES = %w[QA QB QC QD QE].freeze

  setup do
    # Five playable products, each sold in its own country; Alpha is a far wrong guess.
    @alpha = create_equator_country("AA", lon: 40, name: "Alpha")
    SALE_ISO_CODES.each.with_index(1) do |iso_code, index|
      country = create_equator_country(iso_code, lon: index * 2, name: "Country #{iso_code}")
      create_product(code: "P#{index}", countries: [ country ])
    end
  end

  test "GET / without a game offers Play, credits Open Food Facts, and writes nothing" do
    assert_no_difference(-> { database_row_count }) { get "/" }

    assert_response :ok
    assert_select "form[action='/game'][method=post]" do
      assert_select "button", text: "Play"
    end
    assert_select "#map", count: 0
    assert_select "footer a[href=?]", "https://openfoodfacts.org",
      text: "Contains data from Open Food Facts, available under the Open Database License"
  end

  test "GET / with fewer than 5 playable products says there are no chips yet" do
    Product.last.destroy

    get "/"

    assert_includes response.body, "No chips yet"
    assert_select "form[action='/game']", count: 0
  end

  test "POST /game starts a game: round 1 / 5, total 0, the packet, and a guess form without the answer" do
    post "/game"
    assert_redirected_to "/"
    assert_response :see_other
    follow_redirect!

    product = current_product
    assert_select "header", text: %r{Round 1 / 5}
    assert_select "#total", text: "Total: 0"
    assert_select "img[src=?][alt=?]", product.image_url, "Chips packet"
    assert_select "a[href=?]", PHOTO_LICENSE_URL, text: PHOTO_CREDIT
    assert_select "#map[data-controller=map][data-map-url-value=?]", "/countries.geojson"
    assert_select "form#guess-form[action='/game/guess'][method=post]" do
      assert_select "input[type=hidden][name=position][value='1']"
      assert_select "input[type=hidden][name=guess]"
      assert_select "input[name=answer], input[name=product_id]", count: 0
    end
    assert_select "#result"
    assert_select "form[action='/game'] button", text: "New game"
    assert_no_match(/\bQ[A-E]\b/, response.body)
    assert_not_includes response.body, PRODUCT_PAGE_URL
  end

  test "a guess returns the result, the reveal, the new total and Next round" do
    start_game
    product = current_product
    expected = Rounds::Evaluator.call(guess: "AA", answers: [ country_of(product) ])

    guess "AA", position: 1

    assert_turbo_stream action: "update", target: "result" do
      assert_select "template", text: /\bAlpha\b/
      assert_select "template", text: /\bWrong\b/
      assert_select "template", text: /\b#{(expected.distance_meters / 1000).round} km\b/
      assert_select "template", text: /\bScore: #{expected.score}\b/
      assert_select "template", text: /\b#{product.name}\b/
      assert_select "template", text: /\b#{product.brand}\b/
      assert_select "template", text: /\bSold in: Country #{country_of(product)}\b/
      assert_select "template a[href=?]", "#{PRODUCT_PAGE_URL}#{product.code}", text: "View on Open Food Facts"
      assert_select "template [data-controller=reveal][data-reveal-iso-codes-value=?][data-reveal-guess-value=?]",
        %(["#{country_of(product)}"]), "AA"
      assert_select "template a[href='/']", text: "Next round"
    end
    assert_turbo_stream action: "update", target: "total" do
      assert_select "template", text: "Total: #{expected.score}"
    end
  end

  test "the result tells how to move on and preloads the next packet" do
    start_game
    guess "AA", position: 1
    next_product = Product.find(session_game.product_ids[1])

    assert_turbo_stream action: "update", target: "result" do
      assert_select "template", text: /Click the map or press Enter for the next round/
      assert_select "template a[href='/'][data-controller='next-round']", text: "Next round"
      assert_select "template img.result-preload[hidden][src=?]", next_product.image_url
    end
  end

  test "after round 5, the hint points to the summary and nothing is preloaded" do
    start_game
    4.times { |index| guess "AA", position: index + 1 }
    guess "AA", position: 5

    assert_turbo_stream action: "update", target: "result" do
      assert_select "template", text: /Click the map or press Enter to see the summary/
      assert_select "template img.result-preload", count: 0
    end
  end

  test "a wrong guess sends the line to draw, a correct guess does not" do
    start_game
    assert_no_match(/reveal-line/, response.body)
    product = current_product
    expected = Rounds::Evaluator.call(guess: "AA", answers: [ country_of(product) ])

    guess "AA", position: 1

    line = JSON.parse(css_select("template [data-reveal-line-value]").sole["data-reveal-line-value"])
    sale_lon = product.countries.sole.boundaries.geometry_n(0).exterior_ring.points.map(&:longitude).max
    assert_in_delta 40, line.dig("guess", 1), 0.01   # the western border of Alpha
    assert_in_delta sale_lon, line.dig("sale", 1), 0.01 # the eastern border of the country of sale
    assert_equal "#{(expected.distance_meters / 1000).round} km", line["label"]
    assert_equal [ [ line["guess"], line["sale"] ] ], line["segments"]

    get "/"
    guess country_of(current_product), position: 2

    assert_select "template [data-controller=reveal]"
    assert_select "template [data-reveal-line-value]", count: 0
  end

  test "a second guess on the same round changes nothing" do
    start_game
    product = current_product
    guess "AA", position: 1
    first_score = Rounds::Evaluator.call(guess: "AA", answers: [ country_of(product) ]).score

    guess country_of(product), position: 1

    assert_redirected_to "/"
    follow_redirect!
    assert_select "header", text: %r{Round 2 / 5}
    assert_select "#total", text: "Total: #{first_score}"
  end

  test "a stale page does not break: a guess for an old round is ignored and the page shows the current round" do
    start_game
    guess country_of(current_product), position: 1 # in a first tab
    get "/"
    guess country_of(current_product), position: 2

    guess "AA", position: 1 # from a second tab, still showing round 1

    assert_redirected_to "/"
    follow_redirect!
    assert_select "header", text: %r{Round 3 / 5}
    assert_select "#total", text: "Total: 10000"
  end

  test "a whole game writes nothing to the database, and ends with a summary and Play again" do
    assert_no_difference(-> { database_row_count }) do
      start_game
      4.times do |index|
        guess country_of(current_product), position: index + 1
        assert_select "template a[href='/']", text: "Next round"
        get "/"
      end
      guess country_of(current_product), position: 5
      assert_select "template a[href='/']", text: "See the summary"
      get "/"
    end

    assert_select "#map", count: 0
    assert_select "img[alt='Chips packet']", count: 5
    SALE_ISO_CODES.each { |iso_code| assert_select "*", text: /Country #{iso_code}/ }
    assert_select "*", text: /\b5000\b/
    assert_select "#total", text: "Total: 25000"
    assert_select "form[action='/game'][method=post] button", text: "Play again"
  end

  test "New game replaces the game at any time" do
    start_game
    guess country_of(current_product), position: 1

    post "/game"
    follow_redirect!

    assert_select "header", text: %r{Round 1 / 5}
    assert_select "#total", text: "Total: 0"
  end

  test "a game belongs to its browser" do
    start_game
    other_browser = open_session

    other_browser.get "/"
    other_browser.assert_select "form[action='/game'] button", text: "Play"
    other_browser.post "/game/guess", params: { position: 1, guess: "AA" }, as: :turbo_stream
    other_browser.assert_redirected_to "/"

    get "/"
    assert_select "header", text: %r{Round 1 / 5}
    assert_select "#total", text: "Total: 0"
  end

  test "the header shows the crisp logo, ChipsGuessr and the question, and the UI never says Sandbox" do
    start_game

    assert_select "header img[src=?][alt='']", "/icon.svg"
    assert_select "header", text: /ChipsGuessr/
    assert_select "header h1", text: "Where are these chips sold?"
    assert_no_match(/sandbox/i, css_select("body").text)
  end

  test "the font is self-hosted: Bricolage Grotesque woff2 files, no Google Fonts" do
    get "/"
    assert_no_match(/fonts\.(googleapis|gstatic)\.com/, response.body)

    stylesheets = css_select("link[rel=stylesheet]").map { |link| link["href"] }.map do |href|
      get href
      response.body
    end.join("\n")
    assert_match(/font-family:\s*"Bricolage Grotesque"/, stylesheets)
    font_urls = stylesheets.scan(/url\("?([^")]+\.woff2)"?\)/).flatten
    assert_not_empty font_urls

    get font_urls.first
    assert_response :ok
    assert_equal "font/woff2", response.media_type
  end

  private
    def start_game
      post "/game"
      follow_redirect!
    end

    def guess(iso_code, position:)
      post "/game/guess", params: { position:, guess: iso_code }, as: :turbo_stream
    end

    # The product of the round on the page, found from its photo.
    def current_product
      Product.find_by!(image_url: css_select("img[alt='Chips packet']").first["src"])
    end

    def country_of(product)
      product.countries.sole.iso_code
    end

    def session_game
      Game.from_session(session[:game])
    end
end
