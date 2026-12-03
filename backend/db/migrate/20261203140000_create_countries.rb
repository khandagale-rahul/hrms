class CreateCountries < ActiveRecord::Migration[8.1]
  def change
    create_table :countries, primary_key: :code, id: { type: :string, limit: 2 } do |t|
      t.string :name, null: false
      t.string :currency_code, limit: 3, null: false
      t.timestamps
    end

    add_index :countries, "lower(name)", unique: true, name: "index_countries_on_lower_name"
    add_index :countries, :currency_code
    add_foreign_key :countries, :exchange_rates, column: :currency_code, primary_key: :currency_code
    add_check_constraint :countries, "code ~ '^[A-Z]{2}$'", name: "countries_code_format"
  end
end
