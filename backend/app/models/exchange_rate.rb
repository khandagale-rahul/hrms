# How many US dollars one unit of a currency is worth, as of a fixed date.
# Salaries stay in local currency; this is used only to compare them in USD.
class ExchangeRate < ApplicationRecord
  REPORTING_CURRENCY = "USD".freeze

  self.primary_key = "currency_code"

  has_many :countries, foreign_key: :currency_code, inverse_of: :exchange_rate, dependent: :restrict_with_error

  normalizes :currency_code, with: ->(code) { code.strip.upcase }

  validates :currency_code, presence: true,
                            format: { with: /\A[A-Z]{3}\z/, message: "must be a 3-letter ISO 4217 code", allow_blank: true },
                            uniqueness: true
  validates :usd_per_unit, presence: true, numericality: { greater_than: 0, allow_nil: true }
  validates :as_of, presence: true
  validate :reporting_currency_is_one

  private

  def reporting_currency_is_one
    return unless currency_code == REPORTING_CURRENCY && usd_per_unit.present? && usd_per_unit != 1

    errors.add(:usd_per_unit, "must be 1 for USD")
  end
end
