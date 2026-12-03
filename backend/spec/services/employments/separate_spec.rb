require "rails_helper"

RSpec.describe Employments::Separate do
  before { travel_to Date.new(2026, 3, 10) }

  let(:employee) { create(:employee, :active, hired_on: Date.new(2024, 1, 15)) }
  let(:attributes) do
    { separated_on: "2026-02-28", separation_category: "resigned", separation_reason: "Moved abroad" }
  end

  def call(overrides = {})
    described_class.new(employee, attributes.merge(overrides)).call
  end

  context "with valid attributes" do
    it "closes the open employment with the date, category and reason" do
      result = call

      expect(result).to be_success
      expect(employee.employments.sole).to have_attributes(separated_on: Date.new(2026, 2, 28),
                                                           separation_category: "resigned",
                                                           separation_reason: "Moved abroad")
      expect(employee.reload).not_to be_active
    end

    it "does not need a reason" do
      expect(call(separation_reason: nil)).to be_success
    end

    it "ignores keys that are not part of a separation" do
      call(hired_on: "2025-01-01")

      expect(employee.employments.sole.hired_on).to eq(Date.new(2024, 1, 15))
    end

    it "ends the employee's sessions and no one else's" do
      user = create(:user, employee: employee)
      user.sessions.create!
      other_session = create(:user).sessions.create!

      call

      expect(user.sessions.reload).to be_empty
      expect(Session.all).to contain_exactly(other_session)
    end

    it "accepts string keys, as controller params provide" do
      expect(described_class.new(employee, attributes.stringify_keys).call).to be_success
    end
  end

  context "with invalid attributes" do
    it "requires a date and a category" do
      result = call(separated_on: nil, separation_category: nil, separation_reason: nil)

      expect(result.errors).to eq({ separated_on: [ "can't be blank" ], separation_category: [ "can't be blank" ] })
    end

    it "reports a date in the future" do
      expect(call(separated_on: "2026-03-11").errors).to eq({ separated_on: [ "can't be in the future" ] })
    end

    it "reports a date before the hire date" do
      expect(call(separated_on: "2024-01-14").errors).to eq({ separated_on: [ "can't be before the hire date" ] })
    end

    it "reports a date before the latest salary" do
      create(:salary, employee: employee, effective_on: Date.new(2026, 3, 1))

      expect(call(separated_on: "2026-02-15").errors)
        .to eq({ separated_on: [ "can't be before the latest salary (2026-03-01)" ] })
    end

    it "reports an unknown category" do
      expect(call(separation_category: "fired").errors).to eq({ separation_category: [ "is not included in the list" ] })
    end

    it "leaves the employee active and their sessions in place" do
      user = create(:user, employee: employee)
      user.sessions.create!

      call(separated_on: nil)

      expect(employee.reload).to be_active
      expect(user.sessions.count).to eq(1)
    end
  end

  it "locks the open employment, so a salary being recorded at the same moment waits" do
    expect(sql_during { call }).to include(a_string_matching(/FROM "employments".*FOR UPDATE/))
  end

  it "refuses an employee who is already separated" do
    call
    result = call(separated_on: "2026-03-01")

    expect(result.errors).to eq({ base: [ "Employee is already separated" ] })
    expect(employee.employments.sole.separated_on).to eq(Date.new(2026, 2, 28))
  end
end
