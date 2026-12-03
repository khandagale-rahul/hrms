class CreateUsers < ActiveRecord::Migration[8.1]
  # A login belongs to an employee and signs in with the employee's email,
  # so users has no name or email of its own.
  def change
    create_table :users do |t|
      t.references :employee, null: false, foreign_key: true, index: { unique: true }
      t.string :password_digest, null: false
      t.string :role, null: false, default: "employee"

      t.timestamps
    end

    add_check_constraint :users, "role IN ('hr_manager', 'employee')", name: "users_role_valid"
  end
end
