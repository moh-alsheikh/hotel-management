FactoryBot.define do
  factory :guest do
    first_name { Faker::Name.first_name }
    last_name  { Faker::Name.last_name }
    email      { Faker::Internet.unique.email }
    phone      { Faker::PhoneNumber.phone_number }
    id_type    { :passport }
    id_number  { Faker::Alphanumeric.alphanumeric(number: 9).upcase }
  end
end
