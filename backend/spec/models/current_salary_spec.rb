require "rails_helper"

RSpec.describe CurrentSalary do
  before { travel_to Date.new(2026, 3, 10) }

  let(:employee) { create(:employee, :active) }

  def record(amount, effective_on)
    create(:salary, employee:, amount:, effective_on:)
  end

  it "is the salary with the latest effective date" do
    record("70000.00", Date.new(2024, 1, 15))
    latest = record("80000.00", Date.new(2025, 4, 1))

    expect(employee.reload.current_salary).to have_attributes(id: latest.id, amount: BigDecimal("80000.00"))
  end

  it "is not replaced by a backdated salary recorded later" do
    record("80000.00", Date.new(2025, 4, 1))
    record("75000.00", Date.new(2024, 7, 1))

    expect(employee.reload.current_salary.amount).to eq(BigDecimal("80000.00"))
  end

  it "has exactly one row per employee" do
    record("70000.00", Date.new(2024, 1, 15))
    record("80000.00", Date.new(2025, 4, 1))
    create(:salary)

    expect(described_class.where(employee:).count).to eq(1)
    expect(described_class.count).to eq(2)
  end

  it "keeps the salary's currency and effective date" do
    record("80000.00", Date.new(2025, 4, 1))

    expect(employee.reload.current_salary).to have_attributes(currency: employee.country.currency_code,
                                                              effective_on: Date.new(2025, 4, 1))
  end

  it "has no row for an employee without salaries" do
    expect(employee.current_salary).to be_nil
  end

  it "is read-only" do
    record("80000.00", Date.new(2025, 4, 1))

    expect { employee.reload.current_salary.update!(amount: 1) }.to raise_error(ActiveRecord::ReadOnlyRecord)
  end
end
