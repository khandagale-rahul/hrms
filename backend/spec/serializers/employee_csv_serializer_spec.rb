require "rails_helper"

RSpec.describe EmployeeCsvSerializer do
  before { travel_to Date.new(2026, 3, 10) }

  let(:india) do
    create(:country, code: "IN", name: "India",
                     exchange_rate: create(:exchange_rate, currency_code: "INR", usd_per_unit: "0.012"))
  end

  def employee_with_salary(full_name: "Asha Rao", amount: "1800000.00")
    employee = create(:employee, :active, full_name: full_name, email: "asha@acme.test", country: india,
                                          department: create(:department, name: "Engineering"),
                                          job_title: create(:job_title, name: "Software Engineer"),
                                          hired_on: Date.new(2024, 1, 15))
    create(:salary, employee: employee, amount: amount, effective_on: Date.new(2024, 1, 15))
    employee
  end

  # Rows as the export reads them: through EmployeeSearch, with the current salary.
  def csv
    rows = EmployeeSearch.new(Employee.all, {}).call.preload(:country, :department, :job_title, :current_employment)
    CSV.parse(described_class.new(rows).to_csv.delete_prefix(described_class::BOM), headers: true)
  end

  it "starts with a UTF-8 byte order mark, so Excel reads names with accents correctly" do
    expect(described_class.new(Employee.none).to_csv).to start_with(described_class::BOM)
  end

  it "writes one row per employee with every field HR keeps" do
    employee = employee_with_salary

    expect(csv.map(&:to_h)).to eq([ {
      "Employee ID" => employee.employee_code,
      "Full name" => "Asha Rao",
      "Email" => "asha@acme.test",
      "Country" => "India",
      "Department" => "Engineering",
      "Job title" => "Software Engineer",
      "Status" => "active",
      "Hire date" => "2024-01-15",
      "Salary" => "1800000.00",
      "Currency" => "INR",
      "Salary (USD)" => "21600.00",
      "Separation date" => nil,
      "Separation category" => nil,
      "Separation reason" => nil
    } ])
  end

  it "includes the separation of a separated employee" do
    employee = employee_with_salary
    employee.employments.sole.update!(separated_on: Date.new(2025, 6, 30), separation_category: "resigned",
                                      separation_reason: "Moved abroad")

    expect(csv.sole.to_h).to include("Status" => "separated", "Separation date" => "2025-06-30",
                                     "Separation category" => "resigned", "Separation reason" => "Moved abroad")
  end

  it "leaves the salary cells empty for an employee without a salary" do
    create(:employee, :active)

    expect(csv.sole.to_h).to include("Salary" => nil, "Currency" => nil, "Salary (USD)" => nil)
  end

  describe "formula injection" do
    [ "=HYPERLINK(\"http://evil.test\")", "+1+1", "-1+1", "@SUM(A1)", "\tTAB", "\rCR" ].each do |value|
      it "prefixes a quote to a cell starting with #{value[0].inspect}, so Excel shows it as text" do
        employee_with_salary(full_name: "x").employments.sole.update!(
          separated_on: Date.new(2025, 6, 30), separation_category: "resigned", separation_reason: value
        )

        expect(csv.sole["Separation reason"]).to eq("'#{value}")
      end
    end

    it "leaves other cells as they are" do
      employee_with_salary(full_name: "Asha Rao")

      expect(csv.sole["Full name"]).to eq("Asha Rao")
    end
  end
end
