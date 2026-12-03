# == Schema Information
#
# Table name: salaries
#
#  id            :bigint           not null, primary key
#  amount        :decimal(14, 2)   not null
#  currency      :string(3)        not null
#  effective_on  :date             not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  changed_by_id :bigint
#  employee_id   :bigint           not null
#
# Indexes
#
#  index_salaries_on_changed_by_id                 (changed_by_id)
#  index_salaries_on_currency                      (currency)
#  index_salaries_on_employee_id_and_effective_on  (employee_id,effective_on) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (changed_by_id => users.id)
#  fk_rails_...  (currency => exchange_rates.currency_code)
#  fk_rails_...  (employee_id => employees.id)
#
# Check Constraints
#
#  salaries_amount_positive  (amount > 0::numeric)
#  salaries_currency_format  (currency::text ~ '^[A-Z]{3}$'::text)
#
# From effective_on, the employee is paid amount (annual gross base) in
# currency. Rows are never changed or deleted: a correction is a new row,
# and the current salary is the one with the latest effective_on.
class Salary < ApplicationRecord
  MAX_AMOUNT = 1_000_000_000_000 # decimal(14, 2)

  belongs_to :employee, inverse_of: :salaries
  # Empty for rows created outside the app (the seed).
  belongs_to :changed_by, class_name: "User", optional: true

  normalizes :currency, with: ->(code) { code.strip.upcase }

  validates :amount, presence: true, numericality: { greater_than: 0, less_than: MAX_AMOUNT, allow_nil: true }
  validates :currency, presence: true
  validates :effective_on, presence: true,
                           uniqueness: { scope: :employee_id, message: "already has a salary on this date" }
  validate :currency_of_employee_country
  validate :effective_on_not_in_future
  validate :within_open_employment
  validate :not_before_salary_in_other_currency

  def readonly?
    persisted? || super
  end

  private

  def currency_of_employee_country
    expected = employee&.country&.currency_code
    return if currency.blank? || expected.nil? || currency == expected

    errors.add(:currency, "must be #{expected}, the currency of the employee's country")
  end

  def effective_on_not_in_future
    errors.add(:effective_on, "can't be in the future") if effective_on&.future?
  end

  # Reads the view directly rather than employee.current_employment, which
  # may be a stale cached association (e.g. right after the employment row
  # is inserted in the same transaction).
  def within_open_employment
    return if employee.nil?

    current = CurrentEmployment.find_by(employee_id: employee.id)
    if current.nil? || !current.open?
      errors.add(:base, "can't be recorded without an open employment")
    elsif effective_on && effective_on < current.hired_on
      errors.add(:effective_on, "can't be before the hire date (#{current.hired_on.iso8601})")
    end
  end

  # After a country change the earlier salaries are in the old currency and
  # new ones in the new country's. A new salary dated before the latest one
  # in another currency would put new-currency pay in the old country's
  # period. The date of the move is not stored, so this is the strictest
  # check available (see ARCHITECTURE.md, business rules).
  def not_before_salary_in_other_currency
    return if employee.nil? || currency.blank? || effective_on.nil?

    latest_on, latest_currency = employee.salaries.where.not(currency: currency)
                                         .order(effective_on: :desc).pick(:effective_on, :currency)
    # The same date is already refused by the one-salary-per-day rule.
    return if latest_on.nil? || effective_on >= latest_on

    errors.add(:effective_on, "can't be before the latest salary in #{latest_currency} (#{latest_on.iso8601})")
  end
end
