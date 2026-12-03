# == Schema Information
#
# Table name: countries
#
#  code          :string(2)        not null, primary key
#  currency_code :string(3)        not null
#  name          :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_countries_on_currency_code  (currency_code)
#  index_countries_on_lower_name     (lower((name)::text)) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (currency_code => exchange_rates.currency_code)
#
# Check Constraints
#
#  countries_code_format  (code::text ~ '^[A-Z]{2}$'::text)
#
# A country employees work in. Its currency is the one their salaries are paid in.
class Country < ApplicationRecord
  self.primary_key = "code"

  belongs_to :exchange_rate, foreign_key: :currency_code, inverse_of: :countries
  has_many :employees, foreign_key: :country_code, inverse_of: :country, dependent: :restrict_with_error

  normalizes :code, with: ->(code) { code.strip.upcase }
  normalizes :name, with: ->(name) { name.squish }

  validates :code, presence: true,
                   format: { with: /\A[A-Z]{2}\z/, message: "must be a 2-letter ISO 3166 code", allow_blank: true },
                   uniqueness: true
  validates :name, presence: true, uniqueness: { case_sensitive: false }
end
