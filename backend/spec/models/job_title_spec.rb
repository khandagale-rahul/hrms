require "rails_helper"

RSpec.describe JobTitle do
  describe "validations" do
    it "is valid with a name" do
      expect(build(:job_title)).to be_valid
    end

    it "requires a name" do
      job_title = build(:job_title, name: " ")

      expect(job_title).not_to be_valid
      expect(job_title.errors[:name]).to include("can't be blank")
    end

    it "requires a name that is unique regardless of case" do
      create(:job_title, name: "Software Engineer")
      job_title = build(:job_title, name: "software engineer")

      expect(job_title).not_to be_valid
      expect(job_title.errors[:name]).to include("has already been taken")
    end
  end

  describe "normalization" do
    it "squishes whitespace in the name" do
      expect(build(:job_title, name: "  Software   Engineer ").name).to eq("Software Engineer")
    end
  end

  describe "database constraints" do
    it "rejects a missing name" do
      expect { described_class.insert_all!([ { name: nil } ]) }
        .to raise_error(ActiveRecord::NotNullViolation)
    end

    it "rejects a name that differs only in case" do
      described_class.insert_all!([ { name: "Software Engineer" } ])

      expect { described_class.insert_all!([ { name: "software engineer" } ]) }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe "employees" do
    it "cannot be destroyed while it still has employees" do
      record = create(:job_title)
      create(:employee, job_title: record)

      expect(record.destroy).to be(false)
      expect(record.errors[:base]).to include("Cannot delete record because dependent employees exist")
    end
  end
end
