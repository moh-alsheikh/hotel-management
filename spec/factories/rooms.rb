FactoryBot.define do
  factory :room do
    association :hotel
    sequence(:number) { |n| "10#{n}" }
    floor { 1 }
    room_type { :single }
    capacity { 2 }
    price_per_night { 150.00 }
    amenities { { wifi: true, tv: true } }
    status { :available }

    trait :double do
      room_type { :double }
      capacity { 2 }
      price_per_night { 200.00 }
    end

    trait :suite do
      room_type { :suite }
      capacity { 4 }
      price_per_night { 400.00 }
    end

    trait :deluxe do
      room_type { :deluxe }
      capacity { 2 }
      price_per_night { 300.00 }
    end

    trait :occupied do
      status { :occupied }
    end

    trait :cleaning do
      status { :cleaning }
    end

    trait :maintenance do
      status { :maintenance }
    end
  end
end
