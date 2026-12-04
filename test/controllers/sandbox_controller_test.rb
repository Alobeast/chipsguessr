require "test_helper"

class SandboxControllerTest < ActionDispatch::IntegrationTest
  PHOTO_CREDIT = "Photo: Open Food Facts contributors, CC BY-SA 3.0"
  PHOTO_LICENSE_URL = "https://creativecommons.org/licenses/by-sa/3.0/"
  PRODUCT_PAGE_URL = "https://world.openfoodfacts.org/product/"

  test "GET / shows the photo of a product sold in at most 3 countries, credited, with its id in the form" do
    alpha = create_equator_country("AA", lon: 0, name: "Alpha")
    others = %w[BB CC DD].each_with_index.map { |iso_code, index| create_equator_country(iso_code, lon: 2 + index * 2) }
    create_product(code: "4", countries: [ alpha, *others ])
    product = create_product(code: "0001", countries: [ alpha ])

    get "/"

    assert_response :ok
    assert_select "img[src=?][alt=?]", product.image_url, "Chips packet"
    assert_select "a[href=?]", PHOTO_LICENSE_URL, text: PHOTO_CREDIT
    assert_select "#map[data-controller=map][data-map-url-value=?]", "/countries.geojson"
    assert_select "form[action=?][method=post]", "/sandbox/guess" do
      assert_select "input[type=hidden][name=product_id][value=?]", product.id.to_s
      assert_select "input[type=hidden][name=guess]"
      assert_select "input[name=answer]", count: 0
    end
    assert_select "#result"
  end

  test "GET / reveals neither the iso codes nor the product page before the guess" do
    product = create_product(code: "0001", name: "Secret name", countries: [
      create_equator_country("QX", lon: 0, name: "Qux"),
      create_equator_country("QZ", lon: 2, name: "Quz")
    ])

    get "/"

    assert_select "input[name=product_id][value=?]", product.id.to_s
    assert_no_match(/\bQ[XZ]\b/, response.body)
    assert_not_includes response.body, PRODUCT_PAGE_URL
    assert_select "img[alt=?]", "Secret name", count: 0
  end

  test "GET / without any product says there are no chips yet, and the footer credits Open Food Facts" do
    get "/"

    assert_response :ok
    assert_includes response.body, "No chips yet"
    assert_select "footer a[href=?]", "https://openfoodfacts.org",
      text: "Contains data from Open Food Facts, available under the Open Database License"
  end

  test "GET / never draws a product whose barcode country is not one of its countries" do
    create_product(code: "4903015560230", gs1_iso_codes: %w[JP],
      countries: [ create_equator_country("FR", lon: 0, name: "France") ])

    get "/"

    assert_includes response.body, "No chips yet"
  end

  test "a wrong guess shows the guessed country, Wrong, the distance, the score and the product" do
    create_equator_country("AA", lon: 0, name: "Alpha")
    charlie = create_equator_country("CC", lon: 2, name: "Charlie")
    delta = create_equator_country("DD", lon: 4, name: "Delta")
    product = create_product(code: "0001", name: "Paprika", brand: "Crunchy", countries: [ delta, charlie ])
    expected = Rounds::Evaluator.call(guess: "AA", answers: [ "CC", "DD" ])

    post "/sandbox/guess", params: { product_id: product.id, guess: "AA" }, as: :turbo_stream

    assert_turbo_stream action: "update", target: "result" do
      assert_select "template", text: /\bAlpha\b/
      assert_select "template", text: /\bWrong\b/
      assert_select "template", text: /\b#{(expected.distance_meters / 1000).round} km\b/
      assert_select "template", text: /\bScore: #{expected.score}\b/
      assert_select "template", text: /\bPaprika\b/
      assert_select "template", text: /\bCrunchy\b/
      assert_select "template", text: /\bSold in: Charlie, Delta\b/
    end
    assert_includes response.body, %(href="#{PRODUCT_PAGE_URL}0001")
    assert_includes response.body, "View on Open Food Facts"
  end

  test "a guess in any of the product's countries is correct and scores 5000" do
    alpha = create_equator_country("AA", lon: 0, name: "Alpha")
    bravo = create_equator_country("BB", lon: 2, name: "Bravo")
    product = create_product(code: "0001", countries: [ alpha, bravo ])

    post "/sandbox/guess", params: { product_id: product.id, guess: "BB" }, as: :turbo_stream

    assert_turbo_stream action: "update", target: "result" do
      assert_select "template", text: /Correct!/
      assert_select "template", text: /\bScore: 5000\b/
    end
  end

  test "after the guess, the result holds the iso codes of the countries of sale and the guess, for the map" do
    create_equator_country("AA", lon: 0, name: "Alpha")
    product = create_product(code: "0001", countries: [
      create_equator_country("DD", lon: 4, name: "Delta"),
      create_equator_country("CC", lon: 2, name: "Charlie")
    ])

    post "/sandbox/guess", params: { product_id: product.id, guess: "AA" }, as: :turbo_stream

    assert_turbo_stream action: "update", target: "result" do
      assert_select "template [data-controller=reveal][data-reveal-iso-codes-value=?][data-reveal-guess-value=?]",
        '["CC","DD"]', "AA"
    end
  end

  test "the header shows the crisp logo, ChipsGuessr and the question, and the UI never says Sandbox" do
    create_product(code: "0001", countries: [ create_equator_country("AA", lon: 0, name: "Alpha") ])

    get "/"

    assert_select "header img[src=?][alt='']", "/icon.svg"
    assert_select "header", text: /ChipsGuessr/
    assert_select "header h1", text: "Where are these chips sold?"
    assert_select "header a", text: "New chips"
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
end
