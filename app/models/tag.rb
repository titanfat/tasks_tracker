class Tag < ApplicationRecord
  SYSTEM_NAMES = %w[отчетность операции звонок].freeze

  has_many :task_tags, dependent: :restrict_with_error
  has_many :tasks, through: :task_tags

  validates :name, presence: true, uniqueness: { case_sensitive: false }

  before_update :prevent_system_update
  before_destroy :prevent_system_destroy

  private

  def prevent_system_update
    return unless attribute_in_database(:system)

    errors.add(:base, "System tags cannot be changed")
    throw(:abort)
  end

  def prevent_system_destroy
    return unless system?

    errors.add(:base, "System tags cannot be deleted")
    throw(:abort)
  end
end
