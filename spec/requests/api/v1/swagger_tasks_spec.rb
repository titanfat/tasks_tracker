require "swagger_helper"

RSpec.describe "API V1 Tasks", type: :request do
  let!(:tag) { create(:tag, name: "urgent") }

  path "/api/v1/tasks" do
    get "List tasks and recurring occurrences" do
      tags "Tasks"
      produces "application/json"
      parameter name: :due_date, in: :query, type: :string, format: :date, required: false
      parameter name: :from, in: :query, type: :string, format: :date, required: false
      parameter name: :to, in: :query, type: :string, format: :date, required: false
      parameter name: "statuses[]", in: :query, type: :array, required: false,
                items: { type: :string, enum: %w[pending in_progress done cancelled] },
                collectionFormat: :multi

      response "200", "tasks and occurrences found" do
        schema type: :array,
               items: {
                 oneOf: [
                   { "$ref" => "#/components/schemas/Task" },
                   { "$ref" => "#/components/schemas/TaskOccurrence" }
                 ]
               }

        let(:from) { "2026-06-01" }
        let(:to) { "2026-06-03" }

        before do
          create(:task, title: "One-time task", due_date: Date.new(2026, 6, 2))
          recurring_task = create(:task, title: "Daily task", due_date: Date.new(2026, 6, 1))
          create(:recurrence_rule, task: recurring_task, kind: :daily, interval: 1, starts_on: Date.new(2026, 6, 1))
        end

        run_test!
      end

      response "422", "invalid date filter" do
        schema "$ref" => "#/components/schemas/ErrorResponse"

        let(:from) { "not-a-date" }
        let(:to) { "2026-06-03" }

        run_test!
      end
    end

    post "Create task" do
      tags "Tasks"
      consumes "application/json"
      produces "application/json"
      parameter name: :payload, in: :body, schema: { "$ref" => "#/components/schemas/TaskCreateRequest" }

      response "201", "task created" do
        schema "$ref" => "#/components/schemas/Task"

        let(:payload) do
          {
            task: {
              title: "Recurring task",
              description: "Check patient status",
              due_date: "2026-06-01",
              status: "pending",
              tag_ids: [ tag.id ],
              recurrence_rule: {
                kind: "daily",
                interval: 1,
                starts_on: "2026-06-01"
              }
            }
          }
        end

        run_test!
      end

      response "422", "validation failed" do
        schema "$ref" => "#/components/schemas/ErrorResponse"

        let(:payload) { { task: { title: "", due_date: "" } } }

        run_test!
      end
    end
  end

  path "/api/v1/tasks/{id}" do
    parameter name: :id, in: :path, type: :integer

    get "Show task" do
      tags "Tasks"
      produces "application/json"

      response "200", "task found" do
        schema "$ref" => "#/components/schemas/Task"

        let(:id) { create(:task, tag_ids: [ tag.id ]).id }

        run_test!
      end

      response "404", "task not found" do
        schema "$ref" => "#/components/schemas/ErrorResponse"

        let(:id) { 999_999 }

        run_test!
      end
    end

    patch "Update task" do
      tags "Tasks"
      consumes "application/json"
      produces "application/json"
      parameter name: :payload, in: :body, schema: { "$ref" => "#/components/schemas/TaskUpdateRequest" }

      response "200", "task updated" do
        schema "$ref" => "#/components/schemas/Task"

        let(:id) { create(:task).id }
        let(:payload) { { task: { title: "Updated task", status: "done", tag_ids: [ tag.id ] } } }

        run_test!
      end

      response "422", "validation failed" do
        schema "$ref" => "#/components/schemas/ErrorResponse"

        let(:id) { create(:task).id }
        let(:payload) { { task: { due_date: "" } } }

        run_test!
      end
    end

    delete "Delete task" do
      tags "Tasks"
      produces "application/json"

      response "204", "task deleted" do
        let(:id) { create(:task).id }

        run_test!
      end

      response "404", "task not found" do
        schema "$ref" => "#/components/schemas/ErrorResponse"

        let(:id) { 999_999 }

        run_test!
      end
    end
  end
end
