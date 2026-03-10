FactoryBot.define do
  factory :booking do
    association :hotel
    association :room
    association :guest
    check_in   { Date.today + 7 }
    check_out  { Date.today + 10 }
    guests_count { 1 }
    status     { :confirmed }
    total_price { 450.00 }

    trait :pending do
      status { :pending }
    end

    trait :confirmed do
      status { :confirmed }
    end

    trait :checked_in do
      status { :checked_in }
      check_in  { Date.today - 1 }
      check_out { Date.today + 2 }
    end

    trait :checked_out do
      status { :checked_out }
      check_in  { Date.today - 5 }
      check_out { Date.today - 1 }
    end

    trait :cancelled do
      status { :cancelled }
    end

    trait :today_arrival do
      check_in  { Date.today }
      check_out { Date.today + 3 }
    end
  end
end
