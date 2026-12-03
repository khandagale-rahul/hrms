# Who may see and record salaries. Whose salaries a login sees follows
# EmployeePolicy::Scope, so "who sees whom" is defined once.
class SalaryPolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    can?("salaries.write")
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(employee_id: EmployeePolicy::Scope.new(user, Employee).resolve.select(:id))
    end
  end
end
