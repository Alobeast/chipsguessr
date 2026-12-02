class Country < ApplicationRecord
  ISO_CODE_FORMAT = /\A[A-Z]{2}\z/

  has_and_belongs_to_many :products

  normalizes :iso_code, with: ->(iso_code) { iso_code.strip.upcase }

  validates :name, :boundaries, presence: true
  validates :iso_code, presence: true, format: { with: ISO_CODE_FORMAT }, uniqueness: true
end
