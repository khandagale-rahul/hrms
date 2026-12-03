class CreateCurrentEmployments < ActiveRecord::Migration[8.1]
  # The one place that defines an employee's current employment: the one
  # with the latest hired_on. "Active" means that employment is still open.
  def up
    execute <<~SQL
      CREATE VIEW current_employments AS
      SELECT DISTINCT ON (employee_id)
             id, employee_id, hired_on, separated_on, separation_category, separation_reason, created_at, updated_at
      FROM employments
      ORDER BY employee_id, hired_on DESC
    SQL
  end

  def down
    execute "DROP VIEW current_employments"
  end
end
