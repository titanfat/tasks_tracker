class TaskPresenter
  def initialize(task)
    @task = task
  end

  def as_json(*)
    {
      id: task.id,
      type: "task",
      title: task.title,
      description: task.description,
      due_date: task.due_date&.iso8601,
      status: task.status,
      recurring: task.recurring?,
      recurrence_rule: RecurrenceRulePresenter.new(task.recurrence_rule).as_json,
      tags: task.tags.map { |tag| TagPresenter.new(tag).as_json },
      created_at: task.created_at&.iso8601,
      updated_at: task.updated_at&.iso8601
    }
  end

  private

  attr_reader :task
end
