# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_03_160000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_trgm"

  create_table "countries", primary_key: "code", id: { type: :string, limit: 2 }, force: :cascade do |t|
    t.string "name", null: false
    t.string "currency_code", limit: 3, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_countries_on_lower_name", unique: true
    t.index ["currency_code"], name: "index_countries_on_currency_code"
    t.check_constraint "code::text ~ '^[A-Z]{2}$'::text", name: "countries_code_format"
  end

  create_table "departments", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_departments_on_lower_name", unique: true
  end

  create_table "exchange_rates", primary_key: "currency_code", id: { type: :string, limit: 3 }, force: :cascade do |t|
    t.decimal "usd_per_unit", precision: 18, scale: 8, null: false
    t.date "as_of", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.check_constraint "currency_code::text <> 'USD'::text OR usd_per_unit = 1::numeric", name: "exchange_rates_usd_is_one"
    t.check_constraint "currency_code::text ~ '^[A-Z]{3}$'::text", name: "exchange_rates_currency_code_format"
    t.check_constraint "usd_per_unit > 0::numeric", name: "exchange_rates_usd_per_unit_positive"
  end

  create_table "job_titles", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_job_titles_on_lower_name", unique: true
  end

  add_foreign_key "countries", "exchange_rates", column: "currency_code", primary_key: "currency_code"
end
