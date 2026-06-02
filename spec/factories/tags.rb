FactoryBot.define do
  factory :tag do
    name { Faker::Lorem.unique.word }
    system { false }

    trait :system do
      name { Tag::SYSTEM_NAMES.sample }
      system { true }
    end
  end
end
