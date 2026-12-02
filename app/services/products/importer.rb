module Products
  # Imports chips from the Open Food Facts snapshot (db/data/open_food_facts/chips.json).
  #
  # Products are upserted by code and their countries are replaced, so the import
  # can be run again. ISO codes without a Country are ignored; a product left with
  # no known country is skipped. Each product also stores the countries of its
  # barcode's GS1 prefix. Everything happens in one transaction.
  class Importer
    ATTRIBUTES = %w[code name lang brand image_url].freeze
    REASON_NO_KNOWN_COUNTRY = :no_known_country

    Report = Data.define(:imported, :skipped, :unknown_iso_codes)

    # The countries_products join table, for bulk deletes and inserts.
    class Link < ApplicationRecord
      self.table_name = "countries_products"
    end

    def self.call(path:)
      new(path:).call
    end

    def initialize(path:)
      @path = path
    end

    def call
      @country_ids = Country.pluck(:iso_code, :id).to_h
      @skipped = []
      @unknown_iso_codes = Hash.new(0)
      products = known_country_products

      Product.transaction { save(products) }

      Report.new(imported: products.size, skipped: @skipped, unknown_iso_codes: @unknown_iso_codes.to_h)
    end

    private
      def known_country_products
        entries.filter_map do |entry|
          known, unknown = entry.fetch("iso_codes").partition { |iso_code| @country_ids.key?(iso_code) }
          unknown.each { |iso_code| @unknown_iso_codes[iso_code] += 1 }

          if known.any?
            attributes = entry.slice(*ATTRIBUTES).merge("gs1_iso_codes" => Barcodes::Gs1Country.call(entry.fetch("code")))
            { attributes:, country_ids: @country_ids.values_at(*known) }
          else
            @skipped << { code: entry.fetch("code"), reason: REASON_NO_KNOWN_COUNTRY }
            nil
          end
        end
      end

      def save(products)
        return if products.empty?

        ids = Product.upsert_all(products.pluck(:attributes), unique_by: :code, returning: %w[code id])
          .to_h { |row| [ row["code"], row["id"] ] }
        links = products.flat_map do |product|
          product_id = ids.fetch(product[:attributes]["code"])
          product[:country_ids].map { |country_id| { product_id:, country_id: } }
        end

        Link.where(product_id: ids.values).delete_all
        Link.insert_all(links)
      end

      def entries
        JSON.parse(File.read(@path))
      end
  end
end
