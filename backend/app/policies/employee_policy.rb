# Who may do what with employee records.
class EmployeePolicy < ApplicationPolicy
  def create?
    can?("employees.write")
  end
end
