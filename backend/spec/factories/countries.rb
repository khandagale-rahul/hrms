FactoryBot.define do
  factory :country do
    # Made-up codes ("AA", "AB", ...) so factories never clash with real ones a spec picks.
    sequence(:code) { |n| ("AA".."ZZ").first(n + 1).last }
    sequence(:name) { |n| "Country #{n}" }
    exchange_rate
  end
end
