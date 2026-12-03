require "rails_helper"

RSpec.describe Employees::Update do
  before { travel_to Date.new(2026, 3, 10) }

  let(:employee) { create(:employee, :active, full_name: "Asha Rao", email: "asha@acme.test") }

  def call(attributes)
    described_class.new(employee, attributes).call
  end

  context "with valid attributes" do
    it "updates the profile fields" do
      department = create(:department)

      result = call(full_name: "Asha R. Rao", email: "asha.rao@acme.test", department_id: department.id)

      expect(result).to be_success
      expect(employee.reload).to have_attributes(full_name: "Asha R. Rao", email: "asha.rao@acme.test",
                                                 department_id: department.id)
    end

    it "ignores salary and employment keys" do
      create(:salary, employee: employee, amount: "75000.00")

      call(salary_amount: "1", amount: "1", hired_on: "2025-01-01", separated_on: "2025-06-30")

      expect(employee.reload.current_salary.amount).to eq(BigDecimal("75000.00"))
      expect(employee.current_employment).to have_attributes(hired_on: Date.new(2024, 1, 15), separated_on: nil)
    end

    it "never changes the employee code" do
      code = employee.employee_code

      call(employee_code: "EMP-99999")

      expect(employee.reload.employee_code).to eq(code)
    end

    it "accepts string keys, as controller params provide" do
      expect(call("full_name" => "Asha R. Rao")).to be_success
    end
  end

  context "with invalid attributes" do
    it "saves nothing" do
      call(full_name: "", email: "asha.rao@acme.test")

      expect(employee.reload).to have_attributes(full_name: "Asha Rao", email: "asha@acme.test")
    end

    it "reports errors by field" do
      create(:employee, email: "taken@acme.test")

      expect(call(email: "taken@acme.test").errors).to eq({ email: [ "has already been taken" ] })
    end

    it "reports lookups that do not exist on the id fields the form sends" do
      errors = call(country_code: "ZZ", department_id: 0, job_title_id: 0).errors

      expect(errors).to eq({ country_code: [ "must exist" ], department_id: [ "must exist" ],
                             job_title_id: [ "must exist" ] })
    end
  end

  it "reports the email as taken when the database rejects a duplicate saved concurrently" do
    allow(employee).to receive(:update).and_raise(ActiveRecord::RecordNotUnique)

    expect(call(email: "taken@acme.test").errors).to eq({ email: [ "has already been taken" ] })
  end
end
