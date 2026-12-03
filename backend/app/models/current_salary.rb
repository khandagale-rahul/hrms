# == Schema Information
#
# Table name: current_salaries
#
#  id           :bigint           primary key
#  amount       :decimal(14, 2)
#  currency     :string(3)
#  effective_on :date
#  created_at   :datetime
#  updated_at   :datetime
#  employee_id  :bigint
#
# Read-only model over the current_salaries view: each employee's salary
# with the latest effective date. Record new salaries through Salary.
class CurrentSalary < ApplicationRecord
  self.primary_key = "id"

  belongs_to :employee, inverse_of: :current_salary

  def readonly?
    true
  end
end
