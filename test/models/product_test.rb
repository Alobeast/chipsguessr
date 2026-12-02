require "test_helper"

class ProductTest < ActiveSupport::TestCase
  test "a product needs a code, a name, a brand and an image_url, but not a lang" do
    assert_predicate Product.new(**valid_attributes), :valid?
    assert_predicate Product.new(**valid_attributes.except(:lang)), :valid?

    %i[code name brand image_url].each do |attribute|
      product = Product.new(**valid_attributes.except(attribute))

      assert_predicate product, :invalid?, "without #{attribute}"
      assert_includes product.errors.attribute_names, attribute
    end
  end

  test "two products cannot share a code" do
    Product.create!(**valid_attributes)
    duplicate = Product.new(**valid_attributes, name: "Another name")

    assert_predicate duplicate, :invalid?
    assert_includes duplicate.errors.attribute_names, :code
  end

  test "a product has countries, and a country has products" do
    france = create_equator_country("FR", lon: 0)
    belgium = create_equator_country("BE", lon: 2)
    product = Product.create!(**valid_attributes, countries: [ france, belgium ])

    assert_equal %w[BE FR], Product.find(product.id).countries.pluck(:iso_code).sort
    assert_equal [ product ], france.reload.products.to_a
  end

  test "sold_in_few_countries keeps the products sold in 1 to 3 countries" do
    countries = %w[AA BB CC DD].each_with_index.map { |iso_code, index| create_equator_country(iso_code, lon: index * 2) }
    one = create_product(code: "1", countries: countries.first(1))
    three = create_product(code: "3", countries: countries.first(3))
    create_product(code: "4", countries: countries)
    create_product(code: "0", countries: [])

    assert_equal [ one, three ], Product.sold_in_few_countries.order(:code).to_a
  end

  test "playable keeps the products sold in few countries whose GS1 country is unknown or one of their countries" do
    france, canada, *others = %w[FR CA DE ES].each_with_index.map { |iso_code, index| create_equator_country(iso_code, lon: index * 2) }
    french = create_product(code: "1", gs1_iso_codes: %w[FR MC], countries: [ france ])
    unknown = create_product(code: "2", gs1_iso_codes: [], countries: [ france ])
    shared = create_product(code: "3", gs1_iso_codes: %w[US CA], countries: [ canada ])
    create_product(code: "4", gs1_iso_codes: %w[JP], countries: [ france ])
    create_product(code: "5", gs1_iso_codes: %w[FR MC], countries: [ france, canada, *others ])

    assert_equal [ french, unknown, shared ], Product.playable.order(:code).to_a
  end

  private
    def valid_attributes
      {
        code: "3017620422003",
        name: "Chips nature",
        lang: "fr",
        brand: "Lay's",
        image_url: "https://images.openfoodfacts.org/images/products/301/762/042/2003/front_fr.3.400.jpg"
      }
    end
end
