class TaskOccurrence < ApplicationRecord
  belongs_to :task

  enum :status, {
    pending: 0,
    in_progress: 1,
    done: 2,
    cancelled: 3
  }, default: :pending, validate: true

  validates :occurrence_date, presence: true, uniqueness: { scope: :task_id }
  validates :due_date, presence: true, if: :detached?
end
