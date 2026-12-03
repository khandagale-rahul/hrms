class CreateSalaries < ActiveRecord::Migration[8.1]
  def change
    create_table :salaries do |t|
      t.references :employee, null: false, foreign_key: true, index: false
      t.decimal :amount, precision: 14, scale: 2, null: false
      t.string :currency, limit: 3, null: false
      t.date :effective_on, null: false
      t.timestamps
    end

    # One salary per employee per day. Also serves the current_salaries view.
    add_index :salaries, [ :employee_id, :effective_on ], unique: true
    add_index :salaries, :currency

    add_foreign_key :salaries, :exchange_rates, column: :currency, primary_key: :currency_code

    add_check_constraint :salaries, "amount > 0", name: "salaries_amount_positive"
    add_check_constraint :salaries, "currency ~ '^[A-Z]{3}$'", name: "salaries_currency_format"
  end
end
