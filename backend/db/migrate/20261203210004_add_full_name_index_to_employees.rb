class AddFullNameIndexToEmployees < ActiveRecord::Migration[8.1]
  # For sorting the list by name. The trigram index serves "contains"
  # search but cannot order rows.
  def change
    add_index :employees, [ :full_name, :id ]
  end
end
