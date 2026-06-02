FactoryBot.define do
  factory :task_occurrence do
    task
    occurrence_date { Date.new(2026, 6, 1) }
    status { :pending }
    detached { false }
    title { nil }
    description { nil }
    due_date { nil }
    cancelled { false }
  end
end
