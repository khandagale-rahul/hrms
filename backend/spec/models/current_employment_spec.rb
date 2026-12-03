require "rails_helper"

RSpec.describe CurrentEmployment do
  before { travel_to Date.new(2026, 3, 10) }

  let(:employee) { create(:employee) }

  it "is the employment with the latest hire date, even when it was recorded first" do
    latest = create(:employment, employee:, hired_on: Date.new(2025, 9, 1))
    create(:employment, :separated, employee:, hired_on: Date.new(2020, 2, 1), separated_on: Date.new(2022, 4, 30))

    expect(employee.reload.current_employment.id).to eq(latest.id)
  end

  it "has exactly one row per employee" do
    create(:employment, :separated, employee:, hired_on: Date.new(2020, 2, 1), separated_on: Date.new(2022, 4, 30))
    create(:employment, employee:, hired_on: Date.new(2025, 9, 1))
    create(:employment)

    expect(described_class.where(employee:).count).to eq(1)
    expect(described_class.count).to eq(2)
  end

  it "shows the separation when the latest employment is closed" do
    create(:employment, employee:, separated_on: Date.new(2025, 6, 30),
                        separation_category: "retired", separation_reason: "Reached retirement age")

    current = employee.reload.current_employment

    expect(current).not_to be_open
    expect(current).to have_attributes(separated_on: Date.new(2025, 6, 30),
                                       separation_category: "retired",
                                       separation_reason: "Reached retirement age")
  end

  it "has no row for an employee without employments" do
    expect(employee.current_employment).to be_nil
  end

  it "is read-only" do
    create(:employment, employee:)

    expect { employee.reload.current_employment.update!(hired_on: Date.new(2024, 2, 1)) }
      .to raise_error(ActiveRecord::ReadOnlyRecord)
  end
end
