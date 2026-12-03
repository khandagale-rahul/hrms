# == Schema Information
#
# Table name: exchange_rates
#
#  as_of         :date             not null
#  currency_code :string(3)        not null, primary key
#  usd_per_unit  :decimal(18, 8)   not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Check Constraints
#
#  exchange_rates_currency_code_format   (currency_code::text ~ '^[A-Z]{3}$'::text)
#  exchange_rates_usd_is_one             (currency_code::text <> 'USD'::text OR usd_per_unit = 1::numeric)
#  exchange_rates_usd_per_unit_positive  (usd_per_unit > 0::numeric)
#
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
