require "rails_helper"

RSpec.describe Salary do
  before { travel_to Date.new(2026, 3, 10) }

  describe "validations" do
    it "is valid with an active employee, an amount in their country's currency and an effective date" do
      expect(build(:salary)).to be_valid
    end

    it "requires an employee" do
      salary = build(:salary, employee: nil, currency: "INR")

      expect(salary).not_to be_valid
      expect(salary.errors[:employee]).to include("must exist")
    end

    it "requires an amount" do
      salary = build(:salary, amount: nil)

      expect(salary).not_to be_valid
      expect(salary.errors[:amount]).to include("can't be blank")
    end

    it "requires an amount greater than zero" do
      salary = build(:salary, amount: 0)

      expect(salary).not_to be_valid
      expect(salary.errors[:amount]).to include("must be greater than 0")
    end

    it "rejects an amount too large to store" do
      salary = build(:salary, amount: 1_000_000_000_000)

      expect(salary).not_to be_valid
      expect(salary.errors[:amount]).to include("must be less than 1000000000000")
    end

    it "requires a currency" do
      salary = build(:salary, currency: nil)

      expect(salary).not_to be_valid
      expect(salary.errors[:currency]).to include("can't be blank")
    end

    it "requires the currency of the employee's country" do
      india = create(:country, exchange_rate: create(:exchange_rate, currency_code: "INR"))
      salary = build(:salary, employee: create(:employee, :active, country: india), currency: "EUR")

      expect(salary).not_to be_valid
      expect(salary.errors[:currency]).to include("must be INR, the currency of the employee's country")
    end

    it "requires an effective date" do
      salary = build(:salary, effective_on: nil)

      expect(salary).not_to be_valid
      expect(salary.errors[:effective_on]).to include("can't be blank")
    end

    it "accepts an effective date of today" do
      expect(build(:salary, effective_on: Date.new(2026, 3, 10))).to be_valid
    end

    it "rejects an effective date in the future" do
      salary = build(:salary, effective_on: Date.new(2026, 3, 11))

      expect(salary).not_to be_valid
      expect(salary.errors[:effective_on]).to include("can't be in the future")
    end

    it "accepts an effective date on the hire date" do
      expect(build(:salary, effective_on: Date.new(2024, 1, 15))).to be_valid
    end

    it "rejects an effective date before the current hire date" do
      salary = build(:salary, effective_on: Date.new(2024, 1, 14))

      expect(salary).not_to be_valid
      expect(salary.errors[:effective_on]).to include("can't be before the hire date (2024-01-15)")
    end

    it "rejects a second salary for the same employee on the same date" do
      existing = create(:salary)
      salary = build(:salary, employee: existing.employee, effective_on: existing.effective_on)

      expect(salary).not_to be_valid
      expect(salary.errors[:effective_on]).to include("already has a salary on this date")
    end

    it "rejects a salary for a separated employee" do
      employee = create(:employee)
      create(:employment, :separated, employee:)
      salary = build(:salary, employee:, effective_on: Date.new(2025, 1, 1))

      expect(salary).not_to be_valid
      expect(salary.errors[:base]).to include("can't be recorded without an open employment")
    end

    it "rejects a salary for an employee who was never employed" do
      salary = build(:salary, employee: create(:employee))

      expect(salary).not_to be_valid
      expect(salary.errors[:base]).to include("can't be recorded without an open employment")
    end
  end

  describe "after a country change" do
    # Hired in India, paid in INR, then moved to the US: new salaries are in USD.
    let(:employee) do
      create(:salary, currency: "INR", effective_on: Date.new(2025, 4, 1),
                      employee: create(:employee, :active, hired_on: Date.new(2024, 1, 15), country: india)).employee
    end
    let(:india) { create(:country, exchange_rate: create(:exchange_rate, currency_code: "INR")) }
    let(:usa) { create(:country, exchange_rate: create(:exchange_rate, currency_code: "USD", usd_per_unit: "1")) }

    before { employee.update!(country: usa) }

    def usd_salary(effective_on)
      build(:salary, employee: employee, currency: "USD", effective_on: effective_on)
    end

    it "accepts a salary in the new currency after the latest one in the old currency" do
      expect(usd_salary(Date.new(2025, 9, 1))).to be_valid
    end

    it "rejects a salary in the new currency dated before the latest one in the old currency" do
      salary = usd_salary(Date.new(2025, 1, 1))

      expect(salary).not_to be_valid
      expect(salary.errors[:effective_on]).to eq([ "can't be before the latest salary in INR (2025-04-01)" ])
    end

    it "reports only the date clash for a salary on the same day as the latest one in the old currency" do
      salary = usd_salary(Date.new(2025, 4, 1))

      expect(salary).not_to be_valid
      expect(salary.errors[:effective_on]).to eq([ "already has a salary on this date" ])
    end
  end

  describe "normalization" do
    it "upcases and strips the currency" do
      expect(build(:salary, currency: " inr ").currency).to eq("INR")
    end
  end

  describe "money precision" do
    it "keeps the amount as an exact decimal with 2 places" do
      salary = create(:salary, amount: "1234567.89")

      expect(salary.reload.amount).to eq(BigDecimal("1234567.89"))
    end
  end

  describe "immutability" do
    it "cannot be changed once saved" do
      salary = create(:salary)

      expect { salary.update!(amount: 80_000) }.to raise_error(ActiveRecord::ReadOnlyRecord)
    end

    it "cannot be deleted once saved" do
      salary = create(:salary)

      expect { salary.destroy }.to raise_error(ActiveRecord::ReadOnlyRecord)
    end
  end

  describe "database constraints" do
    let(:employee) { create(:employee, :active) }
    let(:attrs) do
      { employee_id: employee.id, amount: "75000.00", currency: employee.country.currency_code,
        effective_on: Date.new(2024, 1, 15) }
    end

    it "rejects an amount of zero or less" do
      expect { described_class.insert_all!([ attrs.merge(amount: 0) ]) }
        .to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects a malformed currency" do
      expect { described_class.insert_all!([ attrs.merge(currency: "IN") ]) }
        .to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects a currency without an exchange rate" do
      expect { described_class.insert_all!([ attrs.merge(currency: "XYZ") ]) }
        .to raise_error(ActiveRecord::InvalidForeignKey)
    end

    it "rejects two salaries for the same employee on the same date" do
      described_class.insert_all!([ attrs ])

      expect { described_class.insert_all!([ attrs.merge(amount: "80000.00") ]) }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "rejects an unknown employee" do
      expect { described_class.insert_all!([ attrs.merge(employee_id: 0) ]) }
        .to raise_error(ActiveRecord::InvalidForeignKey)
    end
  end
end
