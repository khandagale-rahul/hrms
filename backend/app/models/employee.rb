# == Schema Information
#
# Table name: employees
#
#  id            :bigint           not null, primary key
#  country_code  :string(2)        not null
#  email         :string           not null
#  employee_code :string           not null
#  full_name     :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  department_id :bigint           not null
#  job_title_id  :bigint           not null
#
# Indexes
#
#  index_employees_on_country_code      (country_code)
#  index_employees_on_department_id     (department_id)
#  index_employees_on_employee_code     (employee_code) UNIQUE
#  index_employees_on_full_name_and_id  (full_name,id)
#  index_employees_on_full_name_trgm    (full_name gin_trgm_ops) USING gin
#  index_employees_on_job_title_id      (job_title_id)
#  index_employees_on_lower_email       (lower((email)::text)) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (country_code => countries.code)
#  fk_rails_...  (department_id => departments.id)
#  fk_rails_...  (job_title_id => job_titles.id)
#
# Check Constraints
#
#  employees_employee_code_format  (employee_code::text ~ '^EMP-[0-9]{5}$'::text)
#
# A person who works for ACME. The periods they work for ACME live in
# employments and their pay lives in salaries, never on this row, so the
# same record (and employee code) carries over if they are rehired.
class Employee < ApplicationRecord
  CODE_FORMAT = /\AEMP-\d{5}\z/

  belongs_to :country, foreign_key: :country_code, inverse_of: :employees
  belongs_to :department
  belongs_to :job_title
  has_many :employments, inverse_of: :employee, dependent: :restrict_with_error
  has_one :current_employment, inverse_of: :employee # read-only view, see CurrentEmployment
  has_many :salaries, inverse_of: :employee, dependent: :restrict_with_error
  has_one :current_salary, inverse_of: :employee # read-only view, see CurrentSalary

  # Active and separated are decided only by the current_employments view.
  scope :active, -> { joins(:current_employment).where(current_employments: { separated_on: nil }) }
  scope :separated, -> { joins(:current_employment).where.not(current_employments: { separated_on: nil }) }

  # Assigned by the database on insert (see the employee_code_seq default).
  attr_readonly :employee_code

  normalizes :full_name, with: ->(name) { name.squish }
  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :employee_code, format: { with: CODE_FORMAT, message: "must look like EMP-00001" },
                            uniqueness: true, allow_nil: true
  validates :full_name, presence: true
  validates :email, presence: true,
                    format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true },
                    uniqueness: { case_sensitive: false }

  def active?
    current_employment&.open? || false
  end
end
