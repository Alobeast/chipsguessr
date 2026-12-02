class Product < ApplicationRecord
  # The sandbox only draws products sold in a few countries, so that a guess means something.
  FEW_COUNTRIES = 3

  has_and_belongs_to_many :countries

  validates :name, :brand, :image_url, presence: true
  validates :code, presence: true, uniqueness: true

  # Sold in 1 to FEW_COUNTRIES countries (a product without any country is excluded).
  scope :sold_in_few_countries, -> {
    where(id: joins(:countries).group(:id).having("count(*) <= ?", FEW_COUNTRIES).select(:id))
  }

  # Rule B: Open Food Facts countries are where a product was scanned. A product is
  # playable when its barcode's GS1 country is unknown or one of its countries of sale.
  scope :playable, -> {
    sold_in_few_countries.where(<<~SQL)
      cardinality(products.gs1_iso_codes) = 0
      OR EXISTS (
        SELECT 1 FROM countries_products
        JOIN countries ON countries.id = countries_products.country_id
        WHERE countries_products.product_id = products.id
          AND countries.iso_code = ANY (products.gs1_iso_codes)
      )
    SQL
  }
end
