# An employee's profile and current employment period. Lookups carry both
# id and name: the detail page shows names, the edit form sends ids.
# Salaries have their own endpoint and serializer: a new salary is a
# business event, not a profile field.
class EmployeeSerializer
  def initialize(employee)
    @employee = employee
  end

  def as_json(*)
    employment = @employee.current_employment

    {
      employee: {
        id: @employee.id,
        employee_code: @employee.employee_code,
        full_name: @employee.full_name,
        email: @employee.email,
        country: {
          code: @employee.country.code,
          name: @employee.country.name,
          currency_code: @employee.country.currency_code
        },
        department: { id: @employee.department.id, name: @employee.department.name },
        job_title: { id: @employee.job_title.id, name: @employee.job_title.name },
        status: @employee.active? ? "active" : "separated",
        hired_on: employment&.hired_on,
        separated_on: employment&.separated_on,
        separation_category: employment&.separation_category,
        separation_reason: employment&.separation_reason
      }
    }
  end
end
