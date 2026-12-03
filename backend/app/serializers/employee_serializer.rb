# An employee's profile. Salaries have their own endpoint and serializer:
# a new salary is a business event, not a profile field.
class EmployeeSerializer
  def initialize(employee)
    @employee = employee
  end

  def as_json(*)
    {
      employee: {
        id: @employee.id,
        employee_code: @employee.employee_code,
        full_name: @employee.full_name,
        email: @employee.email,
        country_code: @employee.country_code,
        department_id: @employee.department_id,
        job_title_id: @employee.job_title_id
      }
    }
  end
end
