module RecurringTasks
  Occurrence = Struct.new(
    :task_id,
    :occurrence_date,
    :status,
    :detached,
    :title,
    :description,
    :due_date,
    :cancelled,
    :persisted,
    :task_occurrence_id,
    keyword_init: true
  )
end
