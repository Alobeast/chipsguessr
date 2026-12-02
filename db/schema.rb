# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_02_155623) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "postgis"

  create_table "countries", force: :cascade do |t|
    t.string "name", null: false
    t.string "iso_code", null: false
    t.geography "boundaries", limit: {srid: 4326, type: "multi_polygon", geographic: true}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["boundaries"], name: "index_countries_on_boundaries", using: :gist
    t.index ["iso_code"], name: "index_countries_on_iso_code", unique: true
  end

  create_table "countries_products", id: false, force: :cascade do |t|
    t.bigint "country_id", null: false
    t.bigint "product_id", null: false
    t.index ["country_id", "product_id"], name: "index_countries_products_on_country_id_and_product_id", unique: true
    t.index ["product_id"], name: "index_countries_products_on_product_id"
  end

  create_table "products", force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.string "lang"
    t.string "brand", null: false
    t.string "image_url", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "gs1_iso_codes", default: [], null: false, array: true
    t.index ["code"], name: "index_products_on_code", unique: true
  end

  add_foreign_key "countries_products", "countries"
  add_foreign_key "countries_products", "products"
end
