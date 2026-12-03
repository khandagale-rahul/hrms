FactoryBot.define do
  factory :exchange_rate do
    # Made-up codes ("AAA", "AAB", ...) so factories never clash with real ones a spec picks.
    sequence(:currency_code) { |n| ("AAA".."ZZZ").first(n + 1).last }
    usd_per_unit { "0.5" }
    as_of { Date.new(2026, 1, 1) }
  end
end
