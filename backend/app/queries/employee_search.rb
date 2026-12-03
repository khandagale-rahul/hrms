# The employees list and export: search, filters and sort over a base
# relation, which is the caller's policy scope, never Employee.all. Each
# row also carries its current salary and that salary in USD.
class EmployeeSearch
  DIRECTIONS = %w[asc desc].freeze
  SALARY_USD = "current_salaries.amount * exchange_rates.usd_per_unit".freeze

  # Sort keys map to SQL only through this allow-list. Salary sorts by its
  # USD value, so salaries in different currencies compare fairly.
  SORTS = {
    "name" => ->(direction) { { full_name: direction, id: direction } },
    "salary" => ->(direction) { Arel.sql("#{SALARY_USD} #{direction} NULLS LAST, employees.id #{direction}") }
  }.freeze

  def initialize(scope, params)
    @scope = scope
    @params = params.to_h.symbolize_keys
  end

  def call
    relation = with_current_salary(@scope)
    relation = search(relation)
    relation = filter(relation)
    sort(relation)
  end

  private

  # LEFT JOINs: an employee without a salary is still listed.
  def with_current_salary(relation)
    relation
      .joins("LEFT JOIN current_salaries ON current_salaries.employee_id = employees.id")
      .joins("LEFT JOIN exchange_rates ON exchange_rates.currency_code = current_salaries.currency")
      .select(
        "employees.*",
        "current_salaries.amount AS current_salary_amount",
        "current_salaries.currency AS current_salary_currency",
        "#{SALARY_USD} AS current_salary_usd"
      )
  end

  # A name containing the text (trigram index), or an exact employee code.
  def search(relation)
    term = @params[:q].to_s.squish
    return relation if term.empty?

    relation.where(
      "employees.full_name ILIKE :contains OR employees.employee_code = :code",
      contains: "%#{Employee.sanitize_sql_like(term)}%",
      code: term.upcase
    )
  end

  # Unknown values match nothing, so they return an empty list, not an error.
  def filter(relation)
    relation = relation.where(country_code: @params[:country].to_s.upcase) if @params[:country].present?
    relation = relation.where(department_id: @params[:department_id]) if @params[:department_id].present?
    relation = relation.where(job_title_id: @params[:job_title_id]) if @params[:job_title_id].present?
    filter_status(relation)
  end

  def filter_status(relation)
    case @params[:status].presence
    when nil then relation
    when "active" then relation.merge(Employee.active)
    when "separated" then relation.merge(Employee.separated)
    else relation.none
    end
  end

  def sort(relation)
    direction = DIRECTIONS.include?(@params[:direction]) ? @params[:direction] : "asc"
    order = SORTS.fetch(@params[:sort], SORTS.fetch("name"))
    relation.order(order.call(direction))
  end
end
