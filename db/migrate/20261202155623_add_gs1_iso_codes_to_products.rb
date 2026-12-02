class AddGs1IsoCodesToProducts < ActiveRecord::Migration[8.1]
  def change
    add_column :products, :gs1_iso_codes, :string, array: true, default: [], null: false
  end
end
