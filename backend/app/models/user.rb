# == Schema Information
#
# Table name: users
#
#  id              :bigint           not null, primary key
#  password_digest :string           not null
#  role            :string           default("employee"), not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  employee_id     :bigint           not null
#
# Indexes
#
#  index_users_on_employee_id  (employee_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (employee_id => employees.id)
#
# Check Constraints
#
#  users_role_valid  (role::text = ANY (ARRAY['hr_manager'::character varying, 'employee'::character varying]::text[]))
#
# A login. It belongs to an employee and signs in with the employee's
# email; the role decides what it may do (see the policies).
class User < ApplicationRecord
  ROLES = %w[hr_manager employee].freeze

  # The one place that maps a role to what it may do. The UI and the API
  # check these, never role names, so a new role is a new entry here.
  # Every login may see its own employee record; that needs no permission.
  PERMISSIONS = {
    "hr_manager" => %w[employees.read_all employees.write salaries.write insights.read],
    "employee" => []
  }.freeze
  # A permission no role has yet counts as unknown: give it to a role first.
  KNOWN_PERMISSIONS = PERMISSIONS.values.flatten.uniq.freeze

  belongs_to :employee
  has_many :sessions, dependent: :destroy

  has_secure_password

  # Prefixed, so role_employee? cannot be mistaken for the employee association.
  enum :role, ROLES.index_with(&:itself), prefix: true, validate: true

  validates :employee_id, uniqueness: true

  # Logins whose employee has an open employment.
  scope :active, -> { where(employee: Employee.active) }

  # Like authenticate_by, but finds the login through the employee's email and
  # only for an active employee. Still hashes the password when no login
  # matches, so response time does not reveal whether an email has a login.
  def self.authenticate_by_email(email:, password:)
    return nil if email.blank? || password.blank?

    user = active.joins(:employee).find_by(employees: { email: Employee.normalize_value_for(:email, email) })
    if user
      user.authenticate(password) || nil
    else
      new(password: password)
      nil
    end
  end

  def permissions
    PERMISSIONS.fetch(role)
  end

  def can?(permission)
    raise ArgumentError, "unknown permission: #{permission}" unless KNOWN_PERMISSIONS.include?(permission)

    permissions.include?(permission)
  end
end
