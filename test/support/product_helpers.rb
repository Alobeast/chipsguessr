module ProductHelpers
  private
    # A product of the chips snapshot, sold in the given countries.
    def create_product(code:, countries:, name: "Chips #{code}", brand: "Brand #{code}",
                       image_url: "https://images.openfoodfacts.org/#{code}.400.jpg", gs1_iso_codes: [])
      Product.create!(code:, name:, lang: "en", brand:, image_url:, gs1_iso_codes:, countries:)
    end
end
