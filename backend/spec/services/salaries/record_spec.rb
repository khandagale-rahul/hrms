require "rails_helper"

RSpec.describe Salaries::Record do
  before { travel_to Date.new(2026, 3, 10) }

  let(:india) { create(:country, exchange_rate: create(:exchange_rate, currency_code: "INR")) }
  let(:employee) { create(:employee, :active, country: india, hired_on: Date.new(2024, 1, 15)) }
  let(:actor) { create(:user, :hr_manager) }

  before { create(:salary, employee: employee, amount: "1500000.00", effective_on: Date.new(2024, 1, 15)) }

  def call(attributes)
    described_class.new(employee, attributes, actor: actor).call
  end

  context "with valid attributes" do
    it "records the salary in the employee's country currency" do
      result = call(amount: "1800000.00", effective_on: "2025-04-01")

      expect(result).to be_success
      expect(result.record).to be_persisted
      expect(result.record).to have_attributes(amount: BigDecimal("1800000.00"), currency: "INR",
                                               effective_on: Date.new(2025, 4, 1))
    end

    it "records the actor as the one who entered it" do
      result = call(amount: "1800000.00", effective_on: "2025-04-01")

      expect(result.record.changed_by).to eq(actor)
    end

    it "makes the newest salary the current one" do
      call(amount: "1800000.00", effective_on: "2025-04-01")

      expect(employee.reload.current_salary.amount).to eq(BigDecimal("1800000.00"))
    end

    it "keeps the current salary when a backdated one is recorded" do
      call(amount: "1800000.00", effective_on: "2025-04-01")
      call(amount: "1600000.00", effective_on: "2024-10-01")

      expect(employee.reload.current_salary.amount).to eq(BigDecimal("1800000.00"))
      expect(employee.salaries.count).to eq(3)
    end

    it "accepts string keys, as controller params provide" do
      expect(call("amount" => "1800000.00", "effective_on" => "2025-04-01")).to be_success
    end
  end

  context "with invalid attributes" do
    it "saves nothing" do
      expect { call(amount: "0", effective_on: "2025-04-01") }.not_to change(Salary, :count)
    end

    it "reports an amount that is not positive" do
      result = call(amount: "0", effective_on: "2025-04-01")

      expect(result.errors).to eq({ amount: [ "must be greater than 0" ] })
    end

    it "reports an effective date in the future" do
      result = call(amount: "1800000.00", effective_on: "2026-03-11")

      expect(result.errors).to eq({ effective_on: [ "can't be in the future" ] })
    end

    it "reports an effective date before the hire date" do
      result = call(amount: "1800000.00", effective_on: "2024-01-14")

      expect(result.errors).to eq({ effective_on: [ "can't be before the hire date (2024-01-15)" ] })
    end

    it "reports a second salary on the same date" do
      result = call(amount: "1800000.00", effective_on: "2024-01-15")

      expect(result.errors).to eq({ effective_on: [ "already has a salary on this date" ] })
    end

    it "refuses a salary for a separated employee" do
      employee.employments.sole.update!(separated_on: Date.new(2025, 6, 30), separation_category: "resigned")

      result = call(amount: "1800000.00", effective_on: "2025-04-01")

      expect(result.errors).to eq({ base: [ "can't be recorded without an open employment" ] })
    end
  end

  it "locks the open employment, so a separation running at the same moment waits" do
    statements = sql_during { call(amount: "1800000.00", effective_on: "2025-04-01") }

    expect(statements).to include(a_string_matching(/FROM "employments".*FOR UPDATE/))
  end

  it "reports the date as taken when another request saved a salary for it first" do
    allow_any_instance_of(Salary).to receive(:save).and_raise(ActiveRecord::RecordNotUnique)

    result = call(amount: "1800000.00", effective_on: "2025-04-01")

    expect(result.errors).to eq({ effective_on: [ "already has a salary on this date" ] })
  end
end
