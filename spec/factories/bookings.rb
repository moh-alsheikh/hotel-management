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

    # New booking-system columns (nullable / defaulted — safe before migration runs)
    cancellation_reason { nil }
    deposit_required    { false }
    deposit_amount      { nil }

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

    # no_show will be a valid enum value once the booking-system migration runs.
    # Using the string form keeps the factory forward-compatible and avoids an
    # ArgumentError against the current enum definition during pre-migration runs.
    trait :no_show do
      status { 'no_show' }
    end

    trait :with_cancellation_reason do
      cancellation_reason { 'Guest requested cancellation' }
    end

    # deposit_required trait — uses a transient block so deposit_amount can be
    # computed from total_price without relying on the DB-persisted value (which
    # is overwritten by the calculate_total_price before_create callback).
    trait :deposit_required do
      transient do
        deposit_percentage { 0.5 }
      end

      deposit_required { true }
      deposit_amount   { total_price * deposit_percentage }
    end

    # long_stay trait — 9-night stay (check-in tomorrow, check-out in 10 days).
    # Intended to exercise deposit logic that triggers on extended stays.
    trait :long_stay do
      check_in  { Date.today + 1 }
      check_out { Date.today + 10 }
    end
  end
end
