class CreateEmployments < ActiveRecord::Migration[8.1]
  def change
    create_table :employments do |t|
      t.references :employee, null: false, foreign_key: true, index: false
      t.date :hired_on, null: false
      t.date :separated_on
      t.string :separation_category
      t.text :separation_reason
      t.timestamps
    end

    # Also serves the current_employments view (latest hired_on per employee).
    add_index :employments, [ :employee_id, :hired_on ], unique: true
    add_index :employments, :employee_id, unique: true, where: "separated_on IS NULL",
                                          name: "index_employments_one_open_per_employee"

    add_check_constraint :employments, "(separated_on IS NULL) = (separation_category IS NULL)",
                         name: "employments_separation_date_and_category_together"
    add_check_constraint :employments,
                         "separation_category IN ('resigned', 'terminated', 'retired', 'deceased', 'absconded')",
                         name: "employments_separation_category_valid"
    add_check_constraint :employments, "separated_on >= hired_on", name: "employments_separated_on_after_hired_on"
    add_check_constraint :employments, "separation_reason IS NULL OR separated_on IS NOT NULL",
                         name: "employments_separation_reason_only_when_separated"
  end
end
