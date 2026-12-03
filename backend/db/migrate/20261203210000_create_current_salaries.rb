class CreateCurrentSalaries < ActiveRecord::Migration[8.1]
  # The one place that defines an employee's current salary: the one with
  # the latest effective_on. Lists, sorting, export and insights read this.
  def up
    execute <<~SQL
      CREATE VIEW current_salaries AS
      SELECT DISTINCT ON (employee_id)
             id, employee_id, amount, currency, effective_on, created_at, updated_at
      FROM salaries
      ORDER BY employee_id, effective_on DESC
    SQL
  end

  def down
    execute "DROP VIEW current_salaries"
  end
end
