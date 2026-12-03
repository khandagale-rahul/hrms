FactoryBot.define do
  factory :user do
    association :employee, factory: [ :employee, :active ]
    password { "s3cret-pass" }

    trait :hr_manager do
      role { "hr_manager" }
    end
  end
end
