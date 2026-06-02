require "rails_helper"

RSpec.describe "Api::V1::RecurringTasks", type: :request do
  def response_json
    JSON.parse(response.body)
  end

  describe "POST /api/v1/tasks" do
    it "creates a task with recurrence_rule" do
      post "/api/v1/tasks", params: {
        task: {
          title: "Daily round",
          description: "Check patient status",
          due_date: "2026-06-01",
          recurrence_rule: {
            kind: "daily",
            interval: 2,
            starts_on: "2026-06-01"
          }
        }
      }, as: :json

      expect(response).to have_http_status(:created)
      expect(response_json).to include(
        "title" => "Daily round",
        "recurring" => true
      )
      expect(response_json["recurrence_rule"]).to include(
        "kind" => "daily",
        "interval" => 2,
        "starts_on" => "2026-06-01",
        "ends_on" => nil
      )
    end

    it "returns 422 for invalid recurrence_rule" do
      post "/api/v1/tasks", params: {
        task: {
          title: "Invalid recurrence",
          due_date: "2026-06-01",
          recurrence_rule: {
            kind: "monthly_day",
            starts_on: "2026-06-01"
          }
        }
      }, as: :json

      expect(response).to have_http_status(422)
      expect(response_json["error"]).to include(
        "code" => "unprocessable_entity",
        "message" => "Validation failed"
      )
      expect(response_json["error"]["details"]).to include(
        "recurrence_rule.month_day" => [ "Month day is required for monthly_day recurrence" ]
      )
    end
  end

  describe "GET /api/v1/tasks?from=...&to=..." do
    it "returns ordinary tasks and recurring task occurrences for the requested window" do
      ordinary_task = create(:task, title: "One time", due_date: Date.new(2026, 6, 2))
      recurring_task = create(:task, title: "Daily medication", due_date: Date.new(2026, 6, 1))
      create(:recurrence_rule, task: recurring_task, kind: :daily, interval: 1, starts_on: Date.new(2026, 6, 1))

      get "/api/v1/tasks", params: { from: "2026-06-01", to: "2026-06-03" }

      expect(response).to have_http_status(:ok)
      expect(response_json).to contain_exactly(
        include(
          "type" => "task",
          "id" => ordinary_task.id,
          "title" => "One time",
          "due_date" => "2026-06-02"
        ),
        include(
          "type" => "task_occurrence",
          "task_id" => recurring_task.id,
          "occurrence_date" => "2026-06-01",
          "title" => "Daily medication",
          "persisted" => false
        ),
        include(
          "type" => "task_occurrence",
          "task_id" => recurring_task.id,
          "occurrence_date" => "2026-06-02",
          "persisted" => false
        ),
        include(
          "type" => "task_occurrence",
          "task_id" => recurring_task.id,
          "occurrence_date" => "2026-06-03",
          "persisted" => false
        )
      )
    end

    it "uses saved occurrence state when it exists" do
      recurring_task = create(:task, title: "Daily medication", due_date: Date.new(2026, 6, 1), status: :pending)
      create(:recurrence_rule, task: recurring_task, kind: :daily, interval: 1, starts_on: Date.new(2026, 6, 1))
      saved_occurrence = create(
        :task_occurrence,
        task: recurring_task,
        occurrence_date: Date.new(2026, 6, 2),
        status: :done
      )

      get "/api/v1/tasks", params: { from: "2026-06-01", to: "2026-06-03" }

      changed_occurrence = response_json.find { |item| item["occurrence_date"] == "2026-06-02" }
      untouched_occurrences = response_json.reject { |item| item["occurrence_date"] == "2026-06-02" }

      expect(changed_occurrence).to include(
        "id" => saved_occurrence.id,
        "status" => "done",
        "persisted" => true
      )
      expect(untouched_occurrences).to all(include("status" => "pending", "persisted" => false))
    end

    it "skips monthly_day 31 in months without the 31st day" do
      recurring_task = create(:task, title: "Monthly report", due_date: Date.new(2026, 1, 31))
      create(
        :recurrence_rule,
        :monthly_day,
        task: recurring_task,
        month_day: 31,
        starts_on: Date.new(2026, 1, 1)
      )

      get "/api/v1/tasks", params: { from: "2026-01-01", to: "2026-04-30" }

      expect(response_json.pluck("occurrence_date")).to eq(%w[2026-01-31 2026-03-31])
    end

    it "returns occurrences for recurrence without ends_on" do
      recurring_task = create(:task, due_date: Date.new(2026, 6, 1))
      create(:recurrence_rule, task: recurring_task, kind: :daily, interval: 10, starts_on: Date.new(2026, 6, 1))

      get "/api/v1/tasks", params: { from: "2026-07-01", to: "2026-07-31" }

      expect(response).to have_http_status(:ok)
      expect(response_json.pluck("occurrence_date")).to eq(%w[2026-07-01 2026-07-11 2026-07-21 2026-07-31])
    end

    it "ignores specific_dates outside starts_on and ends_on" do
      recurring_task = create(:task, due_date: Date.new(2026, 6, 1))
      create(
        :recurrence_rule,
        :specific_dates,
        task: recurring_task,
        starts_on: Date.new(2026, 6, 1),
        ends_on: Date.new(2026, 6, 30),
        specific_dates: %w[2026-05-30 2026-06-10 2026-07-01]
      )

      get "/api/v1/tasks", params: { from: "2026-05-01", to: "2026-07-31" }

      expect(response_json.pluck("occurrence_date")).to eq(%w[2026-06-10])
    end
  end

  describe "PATCH /api/v1/tasks/:task_id/occurrences/:date" do
    it "changes status only for the selected occurrence date" do
      recurring_task = create(:task, status: :pending, due_date: Date.new(2026, 6, 1))
      create(:recurrence_rule, task: recurring_task, kind: :daily, interval: 1, starts_on: Date.new(2026, 6, 1))

      patch "/api/v1/tasks/#{recurring_task.id}/occurrences/2026-06-02", params: {
        status: "done"
      }, as: :json

      expect(response).to have_http_status(:ok)
      expect(response_json).to include(
        "task_id" => recurring_task.id,
        "occurrence_date" => "2026-06-02",
        "status" => "done",
        "persisted" => true
      )

      get "/api/v1/tasks", params: { from: "2026-06-01", to: "2026-06-03" }

      statuses_by_date = response_json.index_by { |item| item["occurrence_date"] }.transform_values { |item| item["status"] }
      expect(statuses_by_date).to eq(
        "2026-06-01" => "pending",
        "2026-06-02" => "done",
        "2026-06-03" => "pending"
      )
    end

    it "cancels only the selected occurrence" do
      recurring_task = create(:task, due_date: Date.new(2026, 6, 1))
      create(:recurrence_rule, task: recurring_task, kind: :daily, interval: 1, starts_on: Date.new(2026, 6, 1))

      patch "/api/v1/tasks/#{recurring_task.id}/occurrences/2026-06-02", params: {
        cancelled: true
      }, as: :json

      expect(response).to have_http_status(:ok)
      expect(response_json).to include(
        "occurrence_date" => "2026-06-02",
        "cancelled" => true
      )
    end

    it "detaches title, description and due_date only for the selected occurrence" do
      recurring_task = create(
        :task,
        title: "Base title",
        description: "Base description",
        due_date: Date.new(2026, 6, 1)
      )
      create(:recurrence_rule, task: recurring_task, kind: :daily, interval: 1, starts_on: Date.new(2026, 6, 1))

      patch "/api/v1/tasks/#{recurring_task.id}/occurrences/2026-06-02", params: {
        title: "Detached title",
        description: "Detached description",
        due_date: "2026-06-05"
      }, as: :json

      expect(response).to have_http_status(:ok)
      expect(response_json).to include(
        "occurrence_date" => "2026-06-02",
        "title" => "Detached title",
        "description" => "Detached description",
        "due_date" => "2026-06-05",
        "detached" => true
      )

      get "/api/v1/tasks", params: { from: "2026-06-01", to: "2026-06-03" }

      titles_by_date = response_json.index_by { |item| item["occurrence_date"] }.transform_values { |item| item["title"] }
      expect(titles_by_date).to eq(
        "2026-06-01" => "Base title",
        "2026-06-02" => "Detached title",
        "2026-06-03" => "Base title"
      )
    end

    it "returns 404 when the date is not generated by the recurrence rule" do
      recurring_task = create(:task, due_date: Date.new(2026, 6, 1))
      create(:recurrence_rule, task: recurring_task, kind: :daily, interval: 2, starts_on: Date.new(2026, 6, 1))

      patch "/api/v1/tasks/#{recurring_task.id}/occurrences/2026-06-02", params: {
        status: "done"
      }, as: :json

      expect(response).to have_http_status(:not_found)
      expect(response_json["error"]).to include("code" => "not_found")
    end
  end
end
