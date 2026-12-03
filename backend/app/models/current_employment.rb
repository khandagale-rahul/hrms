# == Schema Information
#
# Table name: current_employments
#
#  id                  :bigint           primary key
#  hired_on            :date
#  separated_on        :date
#  separation_category :string
#  separation_reason   :text
#  created_at          :datetime
#  updated_at          :datetime
#  employee_id         :bigint
#
# Read-only model over the current_employments view: each employee's
# employment with the latest hire date. Write to Employment instead.
class CurrentEmployment < ApplicationRecord
  self.primary_key = "id"

  belongs_to :employee, inverse_of: :current_employment

  def open?
    separated_on.nil?
  end

  def readonly?
    true
  end
end
