module Api
  class EmployeesController < BaseController
    def show
      employee = find_employee
      authorize employee

      render json: EmployeeSerializer.new(employee).as_json
    end

    def create
      authorize Employee

      result = Employees::Create.new(create_params, actor: Current.user).call
      if result.success?
        render json: EmployeeSerializer.new(result.record).as_json, status: :created
      else
        render_validation_errors(result.errors)
      end
    end

    def update
      employee = find_employee
      authorize employee

      result = Employees::Update.new(employee, update_params).call
      if result.success?
        render json: EmployeeSerializer.new(result.record).as_json
      else
        render_validation_errors(result.errors)
      end
    end

    private

    # Found through the policy scope, so someone else's record is a 404.
    def find_employee
      policy_scope(Employee)
        .includes(:country, :department, :job_title, :current_employment)
        .find(params[:id])
    end

    # The body is { employee: { ... } }. Rails' JSON param wrapping only wraps
    # Employee columns, so a flat body would silently drop hired_on and salary_amount.
    def create_params
      params.expect(employee: %i[full_name email country_code department_id job_title_id hired_on salary_amount])
    end

    # Profile fields only: salary and employment have their own endpoints.
    def update_params
      params.expect(employee: %i[full_name email country_code department_id job_title_id])
    end
  end
end
