class CreateExchangeRates < ActiveRecord::Migration[8.1]
  def change
    create_table :exchange_rates, primary_key: :currency_code, id: { type: :string, limit: 3 } do |t|
      t.decimal :usd_per_unit, precision: 18, scale: 8, null: false
      t.date :as_of, null: false
      t.timestamps
    end

    add_check_constraint :exchange_rates, "currency_code ~ '^[A-Z]{3}$'", name: "exchange_rates_currency_code_format"
    add_check_constraint :exchange_rates, "usd_per_unit > 0", name: "exchange_rates_usd_per_unit_positive"
    add_check_constraint :exchange_rates, "currency_code <> 'USD' OR usd_per_unit = 1", name: "exchange_rates_usd_is_one"
  end
end
