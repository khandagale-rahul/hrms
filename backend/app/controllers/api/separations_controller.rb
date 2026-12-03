module Api
  # Records an employee's separation. The employee is found through the
  # policy scope, so someone else's record is a 404.
  class SeparationsController < BaseController
    def create
      employee = policy_scope(Employee).find(params[:employee_id])
      authorize employee, :separate?

      result = Employments::Separate.new(employee, separation_params).call
      if result.success?
        render json: EmployeeSerializer.new(employee.reload).as_json, status: :created
      else
        render_validation_errors(result.errors)
      end
    end

    private

    def separation_params
      params.expect(separation: %i[separated_on separation_category separation_reason])
    end
  end
end
