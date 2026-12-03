FactoryBot.define do
  factory :employment do
    employee
    hired_on { Date.new(2024, 1, 15) }

    trait :separated do
      separated_on { Date.new(2025, 6, 30) }
      separation_category { "resigned" }
    end
  end
end
