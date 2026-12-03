module Employees
  # Hires a new employee: the employee, their first employment and their
  # first salary (effective from the hire date, in the country's currency).
  # All three are saved, or none.
  class Create
    EMPLOYEE_FIELDS = %i[full_name email country_code department_id job_title_id].freeze
    # Error fields renamed to what the form sends; unlisted fields keep their name.
    # belongs_to reports on the association, the salary's amount and date come
    # from salary_amount and hired_on.
    FORM_FIELDS = {
      "Employee" => { country: :country_code, department: :department_id, job_title: :job_title_id },
      "Employment" => {},
      "Salary" => { amount: :salary_amount, effective_on: :hired_on }
    }.freeze

    # actor: the User doing the hire, recorded on the first salary.
    def initialize(attributes, actor:)
      @attributes = attributes.to_h.symbolize_keys
      @actor = actor
    end

    def call
      employee = Employee.new(@attributes.slice(*EMPLOYEE_FIELDS))
      errors = validation_errors(employee)
      return Result.failure(errors) if errors.any?

      ActiveRecord::Base.transaction do
        employee.save!
        Employment.create!(employee: employee, hired_on: hired_on)
        Salary.create!(
          employee: employee,
          amount: salary_amount,
          currency: employee.country.currency_code,
          effective_on: hired_on,
          changed_by: @actor
        )
      end

      Result.success(employee)
    rescue ActiveRecord::RecordInvalid => e
      Result.failure(form_errors(e.record))
    rescue ActiveRecord::RecordNotUnique
      # For a brand-new employee only the email index can clash: another
      # request saved the same email after our check.
      Result.failure({ email: [ "has already been taken" ] })
    end

    private

    def hired_on = @attributes[:hired_on]
    def salary_amount = @attributes[:salary_amount]

    # Checks every part of the form before writing, so all errors come back
    # at once. The employment and salary are checked on their own fields only:
    # their links to the employee hold once the employee row exists.
    def validation_errors(employee)
      employee.validate
      employment = Employment.new(hired_on: hired_on).tap(&:validate)
      salary = Salary.new(amount: salary_amount).tap(&:validate)

      form_errors(employee)
        .merge(form_errors(employment, only: [ :hired_on ]))
        .merge(form_errors(salary, only: [ :amount ]))
    end

    def form_errors(record, only: nil)
      errors = record.errors.to_hash
      errors = errors.slice(*only) if only
      fields = FORM_FIELDS.fetch(record.class.name)
      errors.transform_keys { |field| fields.fetch(field, field) }
    end
  end
end
