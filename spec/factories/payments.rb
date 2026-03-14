# frozen_string_literal: true

FactoryBot.define do
  factory :payment do
    association :booking
    association :received_by, factory: :user

    amount         { 150.00 }
    payment_method { :cash }
    payment_date   { Time.current }
    status         { :completed }
    notes          { nil }

    trait :cash do
      payment_method { :cash }
    end

    trait :credit_card do
      payment_method { :credit_card }
    end

    trait :check do
      payment_method { :check }
    end

    trait :bank_transfer do
      payment_method { :bank_transfer }
    end

    trait :deposit do
      payment_method { :deposit }
    end

    trait :completed do
      status { :completed }
    end

    trait :refunded do
      status { :refunded }
    end

    trait :today do
      payment_date { Time.current }
    end

    trait :yesterday do
      payment_date { 1.day.ago }
    end
  end
end
