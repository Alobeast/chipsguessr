class Product < ApplicationRecord
  has_and_belongs_to_many :countries

  validates :name, :brand, :image_url, presence: true
  validates :code, presence: true, uniqueness: true
end
