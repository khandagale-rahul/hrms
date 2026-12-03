require "rails_helper"

RSpec.describe Result do
  describe ".success" do
    it "succeeds and carries the record, with no errors" do
      record = Object.new
      result = described_class.success(record)

      expect(result).to be_success
      expect(result).not_to be_failure
      expect(result.record).to be(record)
      expect(result.errors).to eq({})
    end
  end

  describe ".failure" do
    it "fails and carries errors keyed by field" do
      result = described_class.failure({ email: [ "has already been taken" ] })

      expect(result).to be_failure
      expect(result).not_to be_success
      expect(result.errors).to eq({ email: [ "has already been taken" ] })
    end

    it "accepts a model's validation errors" do
      department = Department.new
      department.validate

      result = described_class.failure(department.errors, record: department)

      expect(result.errors).to eq({ name: [ "can't be blank" ] })
      expect(result.record).to be(department)
    end

    it "refuses to fail without any errors" do
      expect { described_class.failure({}) }.to raise_error(ArgumentError)
    end
  end

  it "cannot be changed after it is built" do
    expect(described_class.success(nil)).to be_frozen
  end
end
