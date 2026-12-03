FactoryBot.define do
  factory :salary do
    employee { association :employee, :active, strategy: :create }
    amount { "75000.00" }
    currency { employee.country.currency_code }
    effective_on { Date.new(2024, 1, 15) }
  end
end
