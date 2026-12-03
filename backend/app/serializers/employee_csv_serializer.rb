# The employees export: one CSV row per employee, built from the same row
# hash as the list, so both show the same values.
class EmployeeCsvSerializer
  # Excel reads a CSV without a byte order mark as ANSI and garbles accents.
  BOM = "﻿".freeze
  # A cell starting with one of these can run as a formula in Excel or
  # Sheets (CSV injection); a leading quote makes it plain text.
  FORMULA_START = /\A[=+\-@\t\r]/

  COLUMNS = {
    "Employee ID" => ->(row) { row[:employee_code] },
    "Full name" => ->(row) { row[:full_name] },
    "Email" => ->(row) { row[:email] },
    "Country" => ->(row) { row.dig(:country, :name) },
    "Department" => ->(row) { row.dig(:department, :name) },
    "Job title" => ->(row) { row.dig(:job_title, :name) },
    "Status" => ->(row) { row[:status] },
    "Hire date" => ->(row) { row[:hired_on] },
    "Salary" => ->(row) { row.dig(:salary, :amount) },
    "Currency" => ->(row) { row.dig(:salary, :currency) },
    "Salary (USD)" => ->(row) { row.dig(:salary, :amount_usd) },
    "Separation date" => ->(row) { row[:separated_on] },
    "Separation category" => ->(row) { row[:separation_category] },
    "Separation reason" => ->(row) { row[:separation_reason] }
  }.freeze

  # employees: rows from EmployeeSearch, which carry the current salary.
  def initialize(employees)
    @employees = employees
  end

  def to_csv
    BOM + CSV.generate do |csv|
      csv << COLUMNS.keys
      @employees.each do |employee|
        row = EmployeeListSerializer.row(employee)
        csv << COLUMNS.values.map { |value| escape(value.call(row)) }
      end
    end
  end

  private

  def escape(value)
    value.is_a?(String) && value.match?(FORMULA_START) ? "'#{value}" : value
  end
end
