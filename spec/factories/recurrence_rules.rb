FactoryBot.define do
  factory :recurrence_rule do
    task
    kind { :daily }
    interval { 1 }
    starts_on { Date.new(2026, 6, 1) }
    ends_on { nil }

    trait :monthly_day do
      kind { :monthly_day }
      month_day { 15 }
    end

    trait :specific_dates do
      kind { :specific_dates }
      specific_dates { %w[2026-06-03 2026-06-10] }
    end

    trait :day_parity do
      kind { :day_parity }
      parity { :odd }
    end
  end
end
