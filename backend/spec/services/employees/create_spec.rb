require "rails_helper"

RSpec.describe Employees::Create do
  before { travel_to Date.new(2026, 3, 10) }

  let(:india) { create(:country, code: "IN", name: "India", exchange_rate: create(:exchange_rate, currency_code: "INR")) }
  let(:department) { create(:department) }
  let(:job_title) { create(:job_title) }
  # let!, so the actor's own employee exists before any "saves nothing" check.
  let!(:actor) { create(:user, :hr_manager) }
  let(:attributes) do
    {
      full_name: "Asha Rao",
      email: "asha@acme.test",
      country_code: india.code,
      department_id: department.id,
      job_title_id: job_title.id,
      hired_on: "2025-04-01",
      salary_amount: "1800000.00"
    }
  end

  def call(overrides = {})
    described_class.new(attributes.merge(overrides), actor: actor).call
  end

  def saved_rows
    [ Employee.count, Employment.count, Salary.count ]
  end

  context "with valid attributes" do
    it "creates the employee with a generated employee code" do
      result = call

      expect(result).to be_success
      expect(result.record).to be_persisted
      expect(result.record).to have_attributes(full_name: "Asha Rao", email: "asha@acme.test",
                                               employee_code: match(/\AEMP-\d{5}\z/))
    end

    it "opens their first employment from the hire date" do
      employee = call.record

      expect(employee).to be_active
      expect(employee.current_employment.hired_on).to eq(Date.new(2025, 4, 1))
    end

    it "records the first salary from the hire date, in the country's currency" do
      employee = call.record

      expect(employee.current_salary).to have_attributes(amount: BigDecimal("1800000.00"), currency: "INR",
                                                         effective_on: Date.new(2025, 4, 1))
    end

    it "records the actor as the one who entered the first salary" do
      expect(call.record.salaries.sole.changed_by).to eq(actor)
    end

    it "accepts string keys, as controller params provide" do
      expect(described_class.new(attributes.stringify_keys, actor: actor).call).to be_success
    end
  end

  context "with invalid attributes" do
    it "saves nothing" do
      create(:employee, email: "asha@acme.test")

      expect { call }.not_to change { saved_rows }
    end

    it "reports employee errors by field" do
      create(:employee, email: "asha@acme.test")

      expect(call.errors).to eq({ email: [ "has already been taken" ] })
    end

    it "reports a missing hire date" do
      expect(call(hired_on: nil).errors).to eq({ hired_on: [ "can't be blank" ] })
    end

    it "reports a hire date in the future once, on the hire date" do
      expect(call(hired_on: "2026-03-11").errors).to eq({ hired_on: [ "can't be in the future" ] })
    end

    it "reports salary errors on salary_amount" do
      expect(call(salary_amount: "0").errors).to eq({ salary_amount: [ "must be greater than 0" ] })
    end

    it "reports lookups that do not exist on the id fields the form sends" do
      errors = call(country_code: "ZZ", department_id: 0, job_title_id: 0).errors

      expect(errors).to eq({ country_code: [ "must exist" ], department_id: [ "must exist" ],
                             job_title_id: [ "must exist" ] })
    end

    it "reports errors from every part of the form at once" do
      errors = call(email: "", hired_on: nil, salary_amount: nil).errors

      expect(errors.keys).to contain_exactly(:email, :hired_on, :salary_amount)
    end
  end

  context "when a write fails after the checks passed" do
    it "saves nothing and reports the failing record's errors on form fields" do
      invalid_salary = Salary.new(amount: 0).tap(&:validate)
      allow(Salary).to receive(:create!).and_raise(ActiveRecord::RecordInvalid.new(invalid_salary))

      result = nil
      expect { result = call }.not_to change { saved_rows }

      expect(result).to be_failure
      expect(result.errors[:salary_amount]).to include("must be greater than 0")
    end

    it "reports the email as taken when the database rejects a duplicate saved concurrently" do
      allow_any_instance_of(Employee).to receive(:save!).and_raise(ActiveRecord::RecordNotUnique)

      result = nil
      expect { result = call }.not_to change { saved_rows }

      expect(result.errors).to eq({ email: [ "has already been taken" ] })
    end
  end
end
