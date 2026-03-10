# frozen_string_literal: true

FactoryBot.define do
  factory :hotel do
    name     { Faker::Company.name + ' Hotel' }
    address  { Faker::Address.full_address }
    phone    { Faker::PhoneNumber.phone_number }
    email    { Faker::Internet.email }
    timezone { 'UTC' }
  end
end
