require "rails_helper"

RSpec.describe "Status database constraints", type: :model do
  it "rejects task statuses outside the enum range" do
    expect do
      ActiveRecord::Base.connection.execute(<<~SQL.squish)
        INSERT INTO tasks (title, due_date, status, created_at, updated_at)
        VALUES ('Invalid status task', '2026-06-01', 9, NOW(), NOW())
      SQL
    end.to raise_error(ActiveRecord::StatementInvalid)
  end

  it "rejects task occurrence statuses outside the enum range" do
    task = create(:task)

    expect do
      ActiveRecord::Base.connection.execute(<<~SQL.squish)
        INSERT INTO task_occurrences (task_id, occurrence_date, status, created_at, updated_at)
        VALUES (#{task.id}, '2026-06-01', 9, NOW(), NOW())
      SQL
    end.to raise_error(ActiveRecord::StatementInvalid)
  end
end
