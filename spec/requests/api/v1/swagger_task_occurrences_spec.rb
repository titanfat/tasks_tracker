require "swagger_helper"

RSpec.describe "API V1 Task Occurrences", type: :request do
  path "/api/v1/tasks/{task_id}/occurrences/{date}" do
    parameter name: :task_id, in: :path, type: :integer
    parameter name: :date, in: :path, type: :string, format: :date

    patch "Update recurring task occurrence" do
      tags "Task Occurrences"
      consumes "application/json"
      produces "application/json"
      parameter name: :payload, in: :body, schema: {
        type: :object,
        properties: {
          status: {
            type: :string,
            enum: %w[pending in_progress done cancelled],
            example: "done"
          },
          cancelled: { type: :boolean, example: false },
          title: { type: :string, example: "Detached occurrence title" },
          description: { type: :string, nullable: true, example: "Detached occurrence description" },
          due_date: { type: :string, format: :date, example: "2026-06-05" }
        }
      }

      response "200", "occurrence updated" do
        schema "$ref" => "#/components/schemas/TaskOccurrence"

        let!(:task) { create(:task, due_date: Date.new(2026, 6, 1)) }
        let!(:recurrence_rule) do
          create(:recurrence_rule, task: task, kind: :daily, interval: 1, starts_on: Date.new(2026, 6, 1))
        end
        let(:task_id) { task.id }
        let(:date) { "2026-06-02" }
        let(:payload) { { status: "done" } }

        run_test!
      end

      response "404", "occurrence date not found in recurrence" do
        schema "$ref" => "#/components/schemas/ErrorResponse"

        let!(:task) { create(:task, due_date: Date.new(2026, 6, 1)) }
        let!(:recurrence_rule) do
          create(:recurrence_rule, task: task, kind: :daily, interval: 2, starts_on: Date.new(2026, 6, 1))
        end
        let(:task_id) { task.id }
        let(:date) { "2026-06-02" }
        let(:payload) { { status: "done" } }

        run_test!
      end

      response "422", "validation failed" do
        schema "$ref" => "#/components/schemas/ErrorResponse"

        let!(:task) { create(:task, due_date: Date.new(2026, 6, 1)) }
        let!(:recurrence_rule) do
          create(:recurrence_rule, task: task, kind: :daily, interval: 1, starts_on: Date.new(2026, 6, 1))
        end
        let(:task_id) { task.id }
        let(:date) { "2026-06-02" }
        let(:payload) { { status: "unknown" } }

        run_test!
      end
    end
  end
end
