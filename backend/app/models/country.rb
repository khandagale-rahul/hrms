# A country employees work in. Its currency is the one their salaries are paid in.
class Country < ApplicationRecord
  self.primary_key = "code"

  belongs_to :exchange_rate, foreign_key: :currency_code, inverse_of: :countries

  normalizes :code, with: ->(code) { code.strip.upcase }
  normalizes :name, with: ->(name) { name.squish }

  validates :code, presence: true,
                   format: { with: /\A[A-Z]{2}\z/, message: "must be a 2-letter ISO 3166 code", allow_blank: true },
                   uniqueness: true
  validates :name, presence: true, uniqueness: { case_sensitive: false }
end
