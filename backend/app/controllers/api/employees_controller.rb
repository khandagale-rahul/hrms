module Api
  class EmployeesController < BaseController
    include Pagy::Method

    PER_PAGE = 25
    MAX_PER_PAGE = 100

    # Filtered, sorted and paged. A page past the last one is empty.
    def index
      authorize Employee

      pagy, page = pagy(:offset, search, limit: PER_PAGE, client_limit: MAX_PER_PAGE, limit_key: "per_page")

      render json: EmployeeListSerializer.new(page, pagy).as_json
    end

    # The list's search, filters and sort, every matching row (not one page).
    def export
      authorize Employee

      send_data EmployeeCsvSerializer.new(search).to_csv,
                filename: "employees-#{Date.current.iso8601}.csv",
                type: :csv
    end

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

    def search
      EmployeeSearch.new(policy_scope(Employee), search_params).call
        .preload(:country, :department, :job_title, :current_employment)
    end

    # page and per_page are read by pagy; the export ignores them.
    def search_params
      params.permit(:q, :country, :department_id, :job_title_id, :status, :sort, :direction, :page, :per_page)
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
