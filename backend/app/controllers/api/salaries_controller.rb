module Api
  # An employee's salary history, and recording a new salary. The employee
  # is found through the policy scope, so someone else's record is a 404.
  class SalariesController < BaseController
    def index
      employee = find_employee
      authorize Salary

      salaries = policy_scope(Salary)
        .where(employee: employee)
        .includes(changed_by: :employee)
        .order(effective_on: :desc)

      render json: SalarySerializer.collection(salaries)
    end

    def create
      employee = find_employee
      authorize Salary

      result = Salaries::Record.new(employee, salary_params, actor: Current.user).call
      if result.success?
        render json: SalarySerializer.new(result.record).as_json, status: :created
      else
        render_validation_errors(result.errors)
      end
    end

    private

    def find_employee
      policy_scope(Employee).find(params[:employee_id])
    end

    # No currency: it always comes from the employee's country.
    def salary_params
      params.expect(salary: %i[amount effective_on])
    end
  end
end
