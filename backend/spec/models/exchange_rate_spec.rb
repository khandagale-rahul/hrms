require "rails_helper"

RSpec.describe ExchangeRate do
  describe "validations" do
    it "is valid with a currency code, a positive rate and an as-of date" do
      expect(build(:exchange_rate)).to be_valid
    end

    it "requires a currency code" do
      rate = build(:exchange_rate, currency_code: nil)

      expect(rate).not_to be_valid
      expect(rate.errors[:currency_code]).to include("can't be blank")
    end

    it "requires a three-letter currency code" do
      rate = build(:exchange_rate, currency_code: "EURO")

      expect(rate).not_to be_valid
      expect(rate.errors[:currency_code]).to include("must be a 3-letter ISO 4217 code")
    end

    it "requires a unique currency code" do
      create(:exchange_rate, currency_code: "EUR")
      rate = build(:exchange_rate, currency_code: "eur")

      expect(rate).not_to be_valid
      expect(rate.errors[:currency_code]).to include("has already been taken")
    end

    it "requires a rate" do
      rate = build(:exchange_rate, usd_per_unit: nil)

      expect(rate).not_to be_valid
      expect(rate.errors[:usd_per_unit]).to include("can't be blank")
    end

    it "requires a rate greater than zero" do
      rate = build(:exchange_rate, usd_per_unit: 0)

      expect(rate).not_to be_valid
      expect(rate.errors[:usd_per_unit]).to include("must be greater than 0")
    end

    it "requires the USD rate to be exactly 1" do
      rate = build(:exchange_rate, currency_code: "USD", usd_per_unit: 1.1)

      expect(rate).not_to be_valid
      expect(rate.errors[:usd_per_unit]).to include("must be 1 for USD")
    end

    it "accepts USD at a rate of 1" do
      expect(build(:exchange_rate, currency_code: "USD", usd_per_unit: 1)).to be_valid
    end

    it "requires an as-of date" do
      rate = build(:exchange_rate, as_of: nil)

      expect(rate).not_to be_valid
      expect(rate.errors[:as_of]).to include("can't be blank")
    end
  end

  describe "normalization" do
    it "upcases and strips the currency code" do
      expect(build(:exchange_rate, currency_code: " inr ").currency_code).to eq("INR")
    end
  end

  describe "money precision" do
    it "keeps the rate as an exact decimal with 8 places" do
      rate = create(:exchange_rate, usd_per_unit: "0.01201234")

      expect(rate.reload.usd_per_unit).to eq(BigDecimal("0.01201234"))
    end
  end

  describe "database constraints" do
    let(:attrs) { { usd_per_unit: 1, as_of: Date.new(2026, 1, 1) } }

    it "rejects a malformed currency code" do
      expect { described_class.insert_all!([ attrs.merge(currency_code: "EU1") ]) }
        .to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects a rate of zero or less" do
      expect { described_class.insert_all!([ attrs.merge(currency_code: "EUR", usd_per_unit: 0) ]) }
        .to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects a USD rate other than 1" do
      expect { described_class.insert_all!([ attrs.merge(currency_code: "USD", usd_per_unit: 2) ]) }
        .to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects a duplicate currency code" do
      described_class.insert_all!([ attrs.merge(currency_code: "EUR") ])

      expect { described_class.insert_all!([ attrs.merge(currency_code: "EUR") ]) }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end
  end
end
