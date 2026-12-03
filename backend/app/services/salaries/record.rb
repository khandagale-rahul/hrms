module Salaries
  # Records a new salary for an employee: a raise, a cut or a backdated
  # correction. Always a new row; the latest effective_on becomes current.
  # The currency is the employee's country currency, never user input.
  class Record
    # actor: the User entering the salary, recorded as its changed_by.
    def initialize(employee, attributes, actor:)
      @employee = employee
      @attributes = attributes.to_h.symbolize_keys
      @actor = actor
    end

    def call
      ActiveRecord::Base.transaction do
        # Employments::Separate locks the same row, so a separation running at
        # the same moment finishes first and the open-employment check sees
        # it (or waits for this salary and checks its date against it).
        @employee.employments.lock.find_by(separated_on: nil)

        salary = Salary.new(
          employee: @employee,
          amount: @attributes[:amount],
          currency: @employee.country.currency_code,
          effective_on: @attributes[:effective_on],
          changed_by: @actor
        )

        if salary.save
          Result.success(salary)
        else
          Result.failure(salary.errors, record: salary)
        end
      end
    rescue ActiveRecord::RecordNotUnique
      # Another request saved a salary for the same date after our check.
      Result.failure({ effective_on: [ "already has a salary on this date" ] })
    end
  end
end
