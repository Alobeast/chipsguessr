module GamesHelper
  METERS_PER_KM = 1000.0
  PHOTO_CREDIT = "Photo: Open Food Facts contributors, CC BY-SA 3.0"
  PHOTO_LICENSE_URL = "https://creativecommons.org/licenses/by-sa/3.0/"
  PRODUCT_PAGE_URL = "https://world.openfoodfacts.org/product/"

  def distance_in_km(meters)
    "#{(meters / METERS_PER_KM).round} km"
  end

  # The names of the countries where the product is sold, sorted.
  def countries_of_sale(product)
    product.countries.order(:name).pluck(:name).join(", ")
  end

  # The line from the guess to the closest country of sale, for the map (JSON-friendly).
  def line_for_map(line, distance_meters)
    {
      segments: line.segments,
      guess: [ line.guess[:lat], line.guess[:lon] ],
      sale: [ line.sale[:lat], line.sale[:lon] ],
      label: distance_in_km(distance_meters)
    }
  end

  # Only shown after the guess: the product page lists the countries of sale.
  def product_page_url(product)
    "#{PRODUCT_PAGE_URL}#{product.code}"
  end
end
