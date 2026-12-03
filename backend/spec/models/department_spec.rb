require "rails_helper"

RSpec.describe Department do
  describe "validations" do
    it "is valid with a name" do
      expect(build(:department)).to be_valid
    end

    it "requires a name" do
      department = build(:department, name: " ")

      expect(department).not_to be_valid
      expect(department.errors[:name]).to include("can't be blank")
    end

    it "requires a name that is unique regardless of case" do
      create(:department, name: "Engineering")
      department = build(:department, name: "ENGINEERING")

      expect(department).not_to be_valid
      expect(department.errors[:name]).to include("has already been taken")
    end
  end

  describe "normalization" do
    it "squishes whitespace in the name" do
      expect(build(:department, name: "  Customer   Support ").name).to eq("Customer Support")
    end
  end

  describe "database constraints" do
    it "rejects a missing name" do
      expect { described_class.insert_all!([ { name: nil } ]) }
        .to raise_error(ActiveRecord::NotNullViolation)
    end

    it "rejects a name that differs only in case" do
      described_class.insert_all!([ { name: "Engineering" } ])

      expect { described_class.insert_all!([ { name: "ENGINEERING" } ]) }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe "employees" do
    it "cannot be destroyed while it still has employees" do
      record = create(:department)
      create(:employee, department: record)

      expect(record.destroy).to be(false)
      expect(record.errors[:base]).to include("Cannot delete record because dependent employees exist")
    end
  end
end
