class TaskOccurrencePresenter
  def initialize(occurrence, task: nil)
    @occurrence = occurrence
    @task = task || Task.includes(:tags).find(occurrence.task_id)
  end

  def as_json(*)
    {
      id: occurrence.task_occurrence_id,
      type: "task_occurrence",
      task_id: occurrence.task_id,
      occurrence_date: occurrence.occurrence_date.iso8601,
      title: occurrence.title,
      description: occurrence.description,
      due_date: occurrence.due_date&.iso8601,
      status: occurrence.status,
      detached: occurrence.detached,
      cancelled: occurrence.cancelled,
      persisted: occurrence.persisted,
      tags: task.tags.map { |tag| TagPresenter.new(tag).as_json }
    }
  end

  private

  attr_reader :occurrence, :task
end
