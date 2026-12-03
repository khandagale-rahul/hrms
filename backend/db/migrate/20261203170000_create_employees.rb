class CreateEmployees < ActiveRecord::Migration[8.1]
  # Codes come from a sequence, so two employees created at the same time
  # never get the same one. Five digits allow up to 99,999 employees.
  EMPLOYEE_CODE_DEFAULT = "'EMP-' || lpad(nextval('employee_code_seq')::text, 5, '0')".freeze

  def up
    execute "CREATE SEQUENCE employee_code_seq"

    create_table :employees do |t|
      t.string :employee_code, null: false, default: -> { EMPLOYEE_CODE_DEFAULT }
      t.string :full_name, null: false
      t.string :email, null: false
      t.string :country_code, limit: 2, null: false
      t.references :department, null: false, foreign_key: true
      t.references :job_title, null: false, foreign_key: true
      t.timestamps
    end

    # Dropping the table also drops the sequence.
    execute "ALTER SEQUENCE employee_code_seq OWNED BY employees.employee_code"

    add_foreign_key :employees, :countries, column: :country_code, primary_key: :code

    add_index :employees, :employee_code, unique: true
    add_index :employees, "lower(email)", unique: true, name: "index_employees_on_lower_email"
    add_index :employees, :country_code
    add_index :employees, :full_name, using: :gin, opclass: :gin_trgm_ops, name: "index_employees_on_full_name_trgm"

    add_check_constraint :employees, "employee_code ~ '^EMP-[0-9]{5}$'", name: "employees_employee_code_format"
  end

  def down
    drop_table :employees
  end
end
