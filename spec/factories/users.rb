# frozen_string_literal: true

FactoryBot.define do
  factory :user do
    first_name { Faker::Name.first_name }
    last_name  { Faker::Name.last_name }
    email      { Faker::Internet.unique.email }
    password   { 'Password123!' }
    role       { :receptionist }
    active     { true }

    trait :admin do
      role { :admin }
    end

    trait :manager do
      role { :manager }
    end

    trait :receptionist do
      role { :receptionist }
    end

    trait :housekeeping do
      role { :housekeeping }
    end

    trait :guest_role do
      role { :guest }
    end
  end
end
