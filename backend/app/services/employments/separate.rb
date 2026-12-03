module Employments
  # Records that an employee left: closes their open employment with a date,
  # a category and an optional reason, and ends their login sessions. Login
  # needs an open employment, so they cannot sign in again.
  class Separate
    FIELDS = %i[separated_on separation_category separation_reason].freeze
    REQUIRED = %i[separated_on separation_category].freeze

    def initialize(employee, attributes)
      @employee = employee
      @attributes = attributes.to_h.symbolize_keys.slice(*FIELDS)
    end

    def call
      ActiveRecord::Base.transaction do
        # Locked, so a concurrent separation waits and then finds none open.
        # Salaries::Record takes the same lock, so a salary and a separation
        # never interleave.
        employment = @employee.employments.lock.find_by(separated_on: nil)
        next Result.failure({ base: [ "Employee is already separated" ] }) if employment.nil?

        employment.assign_attributes(@attributes)
        next Result.failure(employment.errors) unless valid_separation?(employment)

        employment.save!
        end_sessions
        Result.success(employment)
      end
    end

    private

    # The model only requires date and category together, since an open
    # employment has neither; closing one needs both.
    def valid_separation?(employment)
      employment.validate
      REQUIRED.each do |field|
        next if employment.public_send(field).present? || employment.errors.added?(field, :blank)

        employment.errors.add(field, :blank)
      end
      employment.errors.empty?
    end

    def end_sessions
      Session.where(user_id: User.where(employee_id: @employee.id).select(:id)).delete_all
    end
  end
end
