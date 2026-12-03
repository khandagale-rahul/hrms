FactoryBot.define do
  factory :employee do
    sequence(:full_name) { |n| "Employee #{n}" }
    sequence(:email) { |n| "employee#{n}@example.com" }
    country
    department
    job_title

    # An employee with an open employment, as Employees::Create leaves them.
    trait :active do
      transient do
        hired_on { Date.new(2024, 1, 15) }
      end

      after(:create) do |employee, context|
        create(:employment, employee:, hired_on: context.hired_on)
      end
    end
  end
end
