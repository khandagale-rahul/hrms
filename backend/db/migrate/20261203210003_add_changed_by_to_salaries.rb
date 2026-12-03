class AddChangedByToSalaries < ActiveRecord::Migration[8.1]
  # Who entered the salary. Nullable: rows created outside the app (the seed)
  # have no user; every salary entered through the app records one.
  def change
    add_reference :salaries, :changed_by, foreign_key: { to_table: :users }
  end
end
