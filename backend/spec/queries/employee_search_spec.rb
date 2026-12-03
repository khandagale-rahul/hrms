require "rails_helper"

RSpec.describe EmployeeSearch do
  before { travel_to Date.new(2026, 3, 10) }

  let(:india) { create(:country, code: "IN", exchange_rate: create(:exchange_rate, currency_code: "INR", usd_per_unit: "0.012")) }
  let(:usa) { create(:country, code: "US", exchange_rate: create(:exchange_rate, currency_code: "USD", usd_per_unit: "1")) }
  let(:engineering) { create(:department) }
  let(:finance) { create(:department) }
  let(:engineer) { create(:job_title) }
  let(:analyst) { create(:job_title) }

  # Asha earns the most in local currency and the least in USD.
  let!(:asha) { hire("Asha Rao", country: india, department: engineering, job_title: engineer, amount: "1800000.00") }
  let!(:bob) { hire("Bob Stone", country: usa, department: finance, job_title: analyst, amount: "90000.00") }
  let!(:chen) do
    hire("Chen Li", country: usa, department: engineering, job_title: engineer, amount: "120000.00", separated: true)
  end

  def hire(name, country:, department:, job_title:, amount:, separated: false)
    employee = create(:employee, :active, full_name: name, country: country, department: department,
                                          job_title: job_title)
    create(:salary, employee: employee, amount: amount)
    if separated
      employee.employments.sole.update!(separated_on: Date.new(2025, 6, 30), separation_category: "resigned")
    end
    employee
  end

  def search(scope: Employee.all, **params)
    described_class.new(scope, params).call
  end

  it "returns the base relation's employees, by name by default" do
    expect(search).to eq([ asha, bob, chen ])
  end

  it "starts from the base relation it is given, never from every employee" do
    expect(search(scope: Employee.where(id: bob.id))).to eq([ bob ])
  end

  it "adds each employee's current salary and its USD value" do
    row = search(q: "Asha").sole

    expect(row.current_salary_amount).to eq(BigDecimal("1800000.00"))
    expect(row.current_salary_currency).to eq("INR")
    expect(row.current_salary_usd).to eq(BigDecimal("21600.00"))
  end

  describe "search" do
    it "finds names containing the text, ignoring case" do
      expect(search(q: "sTON")).to eq([ bob ])
    end

    it "finds an exact employee code, ignoring case" do
      expect(search(q: chen.employee_code.downcase)).to eq([ chen ])
    end

    it "treats % and _ as plain characters" do
      expect(search(q: "%")).to be_empty
    end

    it "ignores a blank search" do
      expect(search(q: "  ").size).to eq(3)
    end
  end

  describe "filters" do
    it "filters by country code, ignoring case" do
      expect(search(country: "us")).to eq([ bob, chen ])
    end

    it "filters by department" do
      expect(search(department_id: engineering.id.to_s)).to eq([ asha, chen ])
    end

    it "filters by job title" do
      expect(search(job_title_id: analyst.id.to_s)).to eq([ bob ])
    end

    it "filters active employees" do
      expect(search(status: "active")).to eq([ asha, bob ])
    end

    it "filters separated employees" do
      expect(search(status: "separated")).to eq([ chen ])
    end

    it "combines filters" do
      expect(search(country: "US", department_id: engineering.id.to_s, status: "separated")).to eq([ chen ])
    end

    it "returns nothing for an unknown status" do
      expect(search(status: "on_leave")).to be_empty
    end

    it "returns nothing for an id that is not a number" do
      expect(search(department_id: "abc")).to be_empty
    end
  end

  describe "sort" do
    it "sorts by name, descending" do
      expect(search(sort: "name", direction: "desc")).to eq([ chen, bob, asha ])
    end

    it "sorts by salary in USD, so currencies compare fairly" do
      expect(search(sort: "salary")).to eq([ asha, bob, chen ])
    end

    it "sorts by salary in USD, descending" do
      expect(search(sort: "salary", direction: "desc")).to eq([ chen, bob, asha ])
    end

    it "puts employees without a salary last" do
      no_salary = create(:employee, :active, full_name: "Aaron Abel")

      expect(search(sort: "salary").to_a.last).to eq(no_salary)
      expect(search(sort: "salary", direction: "desc").to_a.last).to eq(no_salary)
    end

    it "falls back to name, ascending, for an unknown sort or direction" do
      expect(search(sort: "password_digest", direction: "sideways")).to eq([ asha, bob, chen ])
    end
  end
end
