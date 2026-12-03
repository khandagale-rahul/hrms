# A page of the employees list: each row is the employee's profile plus
# their current salary (selected by EmployeeSearch), and the paging details.
class EmployeeListSerializer
  # Also the source of the CSV export's rows.
  def self.row(employee)
    EmployeeSerializer.new(employee).attributes.merge(salary: salary(employee))
  end

  def self.salary(employee)
    return nil if employee.current_salary_amount.nil?

    {
      amount: SalarySerializer.format_amount(employee.current_salary_amount),
      currency: employee.current_salary_currency,
      amount_usd: SalarySerializer.format_amount(employee.current_salary_usd)
    }
  end
  private_class_method :salary

  def initialize(employees, pagy)
    @employees = employees
    @pagy = pagy
  end

  def as_json(*)
    {
      employees: @employees.map { |employee| self.class.row(employee) },
      meta: {
        page: @pagy.page,
        per_page: @pagy.limit,
        total_count: @pagy.count,
        total_pages: @pagy.pages
      }
    }
  end
end
