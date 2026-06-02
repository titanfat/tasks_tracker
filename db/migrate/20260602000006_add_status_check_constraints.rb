class AddStatusCheckConstraints < ActiveRecord::Migration[7.2]
  def change
    add_check_constraint :tasks, "status IN (0, 1, 2, 3)", name: "tasks_status_allowed"
    add_check_constraint :task_occurrences, "status IN (0, 1, 2, 3)", name: "task_occurrences_status_allowed"
  end
end
