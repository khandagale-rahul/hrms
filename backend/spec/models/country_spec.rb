require "rails_helper"

RSpec.describe Country do
  describe "validations" do
    it "is valid with a code, a name and a currency that has an exchange rate" do
      expect(build(:country)).to be_valid
    end

    it "requires a code" do
      country = build(:country, code: nil)

      expect(country).not_to be_valid
      expect(country.errors[:code]).to include("can't be blank")
    end

    it "requires a two-letter code" do
      country = build(:country, code: "IND")

      expect(country).not_to be_valid
      expect(country.errors[:code]).to include("must be a 2-letter ISO 3166 code")
    end

    it "requires a unique code" do
      create(:country, code: "IN")
      country = build(:country, code: "in")

      expect(country).not_to be_valid
      expect(country.errors[:code]).to include("has already been taken")
    end

    it "requires a name" do
      country = build(:country, name: " ")

      expect(country).not_to be_valid
      expect(country.errors[:name]).to include("can't be blank")
    end

    it "requires a name that is unique regardless of case" do
      create(:country, name: "India")
      country = build(:country, name: "INDIA")

      expect(country).not_to be_valid
      expect(country.errors[:name]).to include("has already been taken")
    end

    it "requires a currency with an exchange rate" do
      country = build(:country, exchange_rate: nil, currency_code: "XYZ")

      expect(country).not_to be_valid
      expect(country.errors[:exchange_rate]).to include("must exist")
    end
  end

  describe "normalization" do
    it "upcases and strips the code" do
      expect(build(:country, code: " in ").code).to eq("IN")
    end

    it "squishes whitespace in the name" do
      expect(build(:country, name: "  United   Kingdom ").name).to eq("United Kingdom")
    end
  end

  describe "associations" do
    it "uses the exchange rate of its currency" do
      rate = create(:exchange_rate, currency_code: "INR")
      country = create(:country, code: "IN", exchange_rate: rate)

      expect(country.currency_code).to eq("INR")
      expect(rate.countries).to contain_exactly(country)
    end
  end

  describe "database constraints" do
    let(:rate) { create(:exchange_rate) }
    let(:attrs) { { code: "IN", name: "India", currency_code: rate.currency_code } }

    it "rejects a malformed code" do
      expect { described_class.insert_all!([ attrs.merge(code: "I1") ]) }
        .to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects a duplicate code" do
      described_class.insert_all!([ attrs ])

      expect { described_class.insert_all!([ attrs.merge(name: "Other") ]) }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "rejects a name that differs only in case" do
      described_class.insert_all!([ attrs ])

      expect { described_class.insert_all!([ attrs.merge(code: "ID", name: "INDIA") ]) }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "rejects a currency without an exchange rate" do
      expect { described_class.insert_all!([ attrs.merge(currency_code: "XYZ") ]) }
        .to raise_error(ActiveRecord::InvalidForeignKey)
    end

    it "prevents deleting an exchange rate a country still uses" do
      described_class.insert_all!([ attrs ])

      expect { rate.delete }.to raise_error(ActiveRecord::InvalidForeignKey)
    end
  end

  describe "employees" do
    it "cannot be destroyed while it still has employees" do
      record = create(:country)
      create(:employee, country: record)

      expect(record.destroy).to be(false)
      expect(record.errors[:base]).to include("Cannot delete record because dependent employees exist")
    end
  end
end
