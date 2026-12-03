# Who may do what with employee records. The scope is the one place that
# decides which employees a login can see; other policies build on it.
class EmployeePolicy < ApplicationPolicy
  def index?
    can?("employees.read_all")
  end

  def export?
    can?("employees.read_all")
  end

  def show?
    can?("employees.read_all") || own_record?
  end

  def create?
    can?("employees.write")
  end

  def update?
    can?("employees.write")
  end

  def separate?
    can?("employees.write")
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if user.can?("employees.read_all")
        scope.all
      else
        scope.where(id: user.employee_id)
      end
    end
  end

  private

  def own_record?
    record.id == user.employee_id
  end
end
