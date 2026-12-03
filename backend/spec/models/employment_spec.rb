require "rails_helper"

RSpec.describe Employment do
  before { travel_to Date.new(2026, 3, 10) }

  describe "validations" do
    it "is valid as an open employment with an employee and a hire date" do
      expect(build(:employment)).to be_valid
    end

    it "requires an employee" do
      employment = build(:employment, employee: nil)

      expect(employment).not_to be_valid
      expect(employment.errors[:employee]).to include("must exist")
    end

    it "requires a hire date" do
      employment = build(:employment, hired_on: nil)

      expect(employment).not_to be_valid
      expect(employment.errors[:hired_on]).to include("can't be blank")
    end

    it "accepts a hire date of today" do
      expect(build(:employment, hired_on: Date.new(2026, 3, 10))).to be_valid
    end

    it "rejects a hire date in the future" do
      employment = build(:employment, hired_on: Date.new(2026, 3, 11))

      expect(employment).not_to be_valid
      expect(employment.errors[:hired_on]).to include("can't be in the future")
    end

    it "allows only one open employment per employee" do
      existing = create(:employment)
      employment = build(:employment, employee: existing.employee, hired_on: Date.new(2025, 1, 1))

      expect(employment).not_to be_valid
      expect(employment.errors[:employee_id]).to include("already has an open employment")
    end

    it "rejects two employments for the same employee starting on the same day" do
      existing = create(:employment, :separated)
      employment = build(:employment, employee: existing.employee, hired_on: existing.hired_on)

      expect(employment).not_to be_valid
      expect(employment.errors[:hired_on]).to include("has already been taken")
    end
  end

  describe "separation" do
    it "is valid with a separation date and a category" do
      expect(build(:employment, :separated)).to be_valid
    end

    it "accepts an optional reason" do
      expect(build(:employment, :separated, separation_reason: "Moved abroad")).to be_valid
    end

    it "accepts every separation category" do
      Employment::SEPARATION_CATEGORIES.each do |category|
        expect(build(:employment, :separated, separation_category: category)).to be_valid
      end
    end

    it "rejects an unknown separation category" do
      employment = build(:employment, :separated, separation_category: "vanished")

      expect(employment).not_to be_valid
      expect(employment.errors[:separation_category]).to include("is not included in the list")
    end

    it "requires a category when a separation date is given" do
      employment = build(:employment, separated_on: Date.new(2025, 6, 30))

      expect(employment).not_to be_valid
      expect(employment.errors[:separation_category]).to include("can't be blank")
    end

    it "requires a separation date when a category is given" do
      employment = build(:employment, separation_category: "resigned")

      expect(employment).not_to be_valid
      expect(employment.errors[:separated_on]).to include("can't be blank")
    end

    it "rejects a reason on an open employment" do
      employment = build(:employment, separation_reason: "Moved abroad")

      expect(employment).not_to be_valid
      expect(employment.errors[:separation_reason]).to include("must be blank")
    end

    it "accepts a separation on the hire date" do
      expect(build(:employment, :separated, separated_on: Date.new(2024, 1, 15))).to be_valid
    end

    it "rejects a separation before the hire date" do
      employment = build(:employment, :separated, separated_on: Date.new(2024, 1, 14))

      expect(employment).not_to be_valid
      expect(employment.errors[:separated_on]).to include("can't be before the hire date")
    end

    it "rejects a separation in the future" do
      employment = build(:employment, :separated, separated_on: Date.new(2026, 3, 11))

      expect(employment).not_to be_valid
      expect(employment.errors[:separated_on]).to include("can't be in the future")
    end

    it "rejects a separation before the latest salary, which would start after they left" do
      employee = create(:salary, effective_on: Date.new(2026, 3, 1)).employee
      employment = employee.employments.sole
      employment.assign_attributes(separated_on: Date.new(2026, 2, 15), separation_category: "resigned")

      expect(employment).not_to be_valid
      expect(employment.errors[:separated_on]).to include("can't be before the latest salary (2026-03-01)")
    end

    it "accepts a separation on the day of the latest salary" do
      employee = create(:salary, effective_on: Date.new(2026, 3, 1)).employee
      employment = employee.employments.sole
      employment.assign_attributes(separated_on: Date.new(2026, 3, 1), separation_category: "resigned")

      expect(employment).to be_valid
    end

    it "allows a new open employment once the earlier one is separated" do
      earlier = create(:employment, :separated)

      expect(build(:employment, employee: earlier.employee, hired_on: Date.new(2026, 1, 5))).to be_valid
    end
  end

  describe "#open?" do
    it "is open until it has a separation date" do
      expect(build(:employment)).to be_open
      expect(build(:employment, :separated)).not_to be_open
    end
  end

  describe "database constraints" do
    let(:employee) { create(:employee) }
    let(:attrs) { { employee_id: employee.id, hired_on: Date.new(2024, 1, 15) } }
    let(:separated) { attrs.merge(separated_on: Date.new(2025, 6, 30), separation_category: "resigned") }

    it "rejects a second open employment for the same employee" do
      described_class.insert_all!([ attrs ])

      expect { described_class.insert_all!([ attrs.merge(hired_on: Date.new(2025, 1, 1)) ]) }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "rejects two employments starting on the same day" do
      described_class.insert_all!([ separated ])

      expect { described_class.insert_all!([ attrs ]) }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "rejects a separation date without a category" do
      expect { described_class.insert_all!([ separated.merge(separation_category: nil) ]) }
        .to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects a category without a separation date" do
      expect { described_class.insert_all!([ separated.merge(separated_on: nil) ]) }
        .to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects an unknown category" do
      expect { described_class.insert_all!([ separated.merge(separation_category: "vanished") ]) }
        .to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects a separation before the hire date" do
      expect { described_class.insert_all!([ separated.merge(separated_on: Date.new(2024, 1, 14)) ]) }
        .to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects a reason on an open employment" do
      expect { described_class.insert_all!([ attrs.merge(separation_reason: "Moved abroad") ]) }
        .to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects an unknown employee" do
      expect { described_class.insert_all!([ attrs.merge(employee_id: 0) ]) }
        .to raise_error(ActiveRecord::InvalidForeignKey)
    end
  end
end
