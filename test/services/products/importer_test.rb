require "test_helper"

module Products
  class ImporterTest < ActiveSupport::TestCase
    setup do
      create_equator_country("FR", lon: 0)
      create_equator_country("BE", lon: 2)
    end

    test "each product of the file becomes a Product with its fields and its countries" do
      import [ product(code: "A", iso_codes: [ "BE", "FR" ]) ]

      imported = Product.find_by!(code: "A")
      assert_equal "Chips A", imported.name
      assert_equal "fr", imported.lang
      assert_equal "Brand A", imported.brand
      assert_equal "https://images.openfoodfacts.org/A.400.jpg", imported.image_url
      assert_equal %w[BE FR], iso_codes_of(imported)
    end

    test "importing again updates by code, replaces the countries and creates no duplicate" do
      import [ product(code: "A", name: "Old", iso_codes: [ "FR" ]) ]
      import [ product(code: "A", name: "New", iso_codes: [ "BE" ]) ]

      assert_equal 1, Product.count
      imported = Product.find_by!(code: "A")
      assert_equal "New", imported.name
      assert_equal [ "BE" ], iso_codes_of(imported)
      assert_equal 1, link_count
    end

    test "unknown ISO codes are ignored, and a product left with no known country is skipped" do
      import [
        product(code: "A", iso_codes: [ "FR", "GI" ]),
        product(code: "B", iso_codes: [ "GI", "XK" ])
      ]

      assert_equal [ "FR" ], iso_codes_of(Product.find_by!(code: "A"))
      assert_nil Product.find_by(code: "B")
    end

    test "the report gives the imported count, the skipped products and the unknown ISO codes with their count" do
      report = import [
        product(code: "A", iso_codes: [ "FR", "GI" ]),
        product(code: "B", iso_codes: [ "GI", "XK" ])
      ]

      assert_equal 1, report.imported
      assert_equal [ { code: "B", reason: :no_known_country } ], report.skipped
      assert_equal({ "GI" => 2, "XK" => 1 }, report.unknown_iso_codes)
    end

    test "the import is one transaction: when a product fails, nothing is saved" do
      assert_raises(ActiveRecord::NotNullViolation) do
        import [
          product(code: "A", iso_codes: [ "FR" ]),
          product(code: "B", name: nil, iso_codes: [ "FR" ])
        ]
      end

      assert_equal 0, Product.count
      assert_equal 0, link_count
    end

    test "the import stores the countries of the barcode's GS1 prefix" do
      import [
        product(code: "4903015560230", iso_codes: [ "FR" ]),
        product(code: "00001422", iso_codes: [ "FR" ])
      ]

      assert_equal %w[JP], Product.find_by!(code: "4903015560230").gs1_iso_codes
      assert_equal [], Product.find_by!(code: "00001422").gs1_iso_codes
    end

    private
      def import(products)
        Tempfile.create([ "chips", ".json" ]) do |file|
          file.write(products.to_json)
          file.flush
          Importer.call(path: file.path)
        end
      end

      # A product as written in db/data/open_food_facts/chips.json.
      def product(code:, iso_codes:, name: "Chips #{code}")
        {
          code: code,
          name: name,
          lang: "fr",
          brand: "Brand #{code}",
          image_url: "https://images.openfoodfacts.org/#{code}.400.jpg",
          iso_codes: iso_codes
        }
      end

      def iso_codes_of(product)
        Product.find(product.id).countries.pluck(:iso_code).sort
      end

      def link_count
        Product.connection.select_value("SELECT count(*) FROM countries_products")
      end
  end
end
