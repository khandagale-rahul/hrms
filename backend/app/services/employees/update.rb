module Employees
  # Changes an employee's profile fields. Pay and employment periods are not
  # profile fields: they change through Salaries::Record and
  # Employments::Separate, so their keys are ignored here.
  class Update
    # The same form as Employees::Create, so the same fields and error names.
    FIELDS = Create::EMPLOYEE_FIELDS
    FORM_FIELDS = Create::FORM_FIELDS.fetch("Employee")

    def initialize(employee, attributes)
      @employee = employee
      @attributes = attributes.to_h.symbolize_keys.slice(*FIELDS)
    end

    def call
      if @employee.update(@attributes)
        Result.success(@employee)
      else
        Result.failure(form_errors)
      end
    rescue ActiveRecord::RecordNotUnique
      # Only the email index can clash: another request saved the same email
      # after our check.
      Result.failure({ email: [ "has already been taken" ] })
    end

    private

    def form_errors
      @employee.errors.to_hash.transform_keys { |field| FORM_FIELDS.fetch(field, field) }
    end
  end
end
