# frozen_string_literal: true

FactoryBot.define do
  factory :hotel do
    name     { Faker::Company.name + ' Hotel' }
    address  { Faker::Address.full_address }
    phone    { Faker::PhoneNumber.phone_number }
    email    { Faker::Internet.email }
    timezone { 'UTC' }

    # New booking-system columns (all have DB defaults — safe before migration runs)
    min_stay_nights { 1 }
    check_in_time   { '14:00' }
    check_out_time  { '11:00' }
  end
end
