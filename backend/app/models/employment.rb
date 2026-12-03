# == Schema Information
#
# Table name: employments
#
#  id                  :bigint           not null, primary key
#  hired_on            :date             not null
#  separated_on        :date
#  separation_category :string
#  separation_reason   :text
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  employee_id         :bigint           not null
#
# Indexes
#
#  index_employments_on_employee_id_and_hired_on  (employee_id,hired_on) UNIQUE
#  index_employments_one_open_per_employee        (employee_id) UNIQUE WHERE (separated_on IS NULL)
#
# Foreign Keys
#
#  fk_rails_...  (employee_id => employees.id)
#
# Check Constraints
#
#  employments_separated_on_after_hired_on            (separated_on >= hired_on)
#  employments_separation_category_valid              (separation_category::text = ANY (ARRAY['resigned'::character varying, 'terminated'::character varying, 'retired'::character varying, 'deceased'::character varying, 'absconded'::character varying]::text[]))
#  employments_separation_date_and_category_together  ((separated_on IS NULL) = (separation_category IS NULL))
#  employments_separation_reason_only_when_separated  (separation_reason IS NULL OR separated_on IS NOT NULL)
#
# One period of an employee working for ACME, from hired_on until a
# separation closes it. An employee is active while one is open.
class Employment < ApplicationRecord
  SEPARATION_CATEGORIES = %w[resigned terminated retired deceased absconded].freeze

  belongs_to :employee, inverse_of: :employments

  enum :separation_category, SEPARATION_CATEGORIES.index_with(&:itself), validate: { allow_nil: true }

  validates :hired_on, presence: true, uniqueness: { scope: :employee_id }
  validates :employee_id, uniqueness: { conditions: -> { where(separated_on: nil) },
                                        message: "already has an open employment" },
                          if: :open?
  validates :separated_on, presence: true, if: :separation_category?
  validates :separation_category, presence: true, if: :separated_on?
  validates :separation_reason, absence: true, if: :open?
  validate :hired_on_not_in_future
  validate :separated_on_within_employment
  validate :separated_on_not_before_latest_salary

  def open?
    separated_on.nil?
  end

  private

  def hired_on_not_in_future
    errors.add(:hired_on, "can't be in the future") if hired_on&.future?
  end

  def separated_on_within_employment
    return if separated_on.blank?

    errors.add(:separated_on, "can't be in the future") if separated_on.future?
    errors.add(:separated_on, "can't be before the hire date") if hired_on && separated_on < hired_on
  end

  # Otherwise the latest salary of this period would start after they left.
  def separated_on_not_before_latest_salary
    return if separated_on.blank? || employee.nil?

    latest = employee.salaries.where(effective_on: hired_on..).maximum(:effective_on)
    return if latest.nil? || separated_on >= latest

    errors.add(:separated_on, "can't be before the latest salary (#{latest.iso8601})")
  end
end
