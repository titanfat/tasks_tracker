class Task < ApplicationRecord
  has_many :task_tags, dependent: :destroy
  has_many :tags, -> { order(:name) }, through: :task_tags
  has_one :recurrence_rule, dependent: :destroy
  has_many :task_occurrences, dependent: :destroy

  enum :status, {
    pending: 0,
    in_progress: 1,
    done: 2,
    cancelled: 3
  }, default: :pending, validate: true

  validates :title, presence: true
  validates :due_date, presence: true
  validates_associated :recurrence_rule

  def recurring?
    recurrence_rule.present?
  end
end
