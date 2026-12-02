class CreateProducts < ActiveRecord::Migration[8.1]
  def change
    create_table :products do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.string :lang
      t.string :brand, null: false
      t.string :image_url, null: false

      t.timestamps
    end

    add_index :products, :code, unique: true

    create_join_table :countries, :products do |t|
      t.index [ :country_id, :product_id ], unique: true
      t.index :product_id
    end
    add_foreign_key :countries_products, :countries
    add_foreign_key :countries_products, :products
  end
end
