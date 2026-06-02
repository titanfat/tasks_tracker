require "rails_helper"

RSpec.describe "Api::V1::Tasks", type: :request do
  def response_json
    JSON.parse(response.body)
  end

  describe "GET /api/v1/tasks" do
    it "returns tasks ordered by due date" do
      later_task = create(:task, due_date: Date.new(2026, 6, 20), title: "Later task")
      earlier_task = create(:task, due_date: Date.new(2026, 6, 10), title: "Earlier task")

      get "/api/v1/tasks"

      expect(response).to have_http_status(:ok)
      expect(response_json.pluck("id")).to eq([ earlier_task.id, later_task.id ])
    end

    it "filters tasks by exact due date" do
      matching_task = create(:task, due_date: Date.new(2026, 6, 10))
      create(:task, due_date: Date.new(2026, 6, 11))

      get "/api/v1/tasks", params: { due_date: "2026-06-10" }

      expect(response).to have_http_status(:ok)
      expect(response_json.pluck("id")).to eq([ matching_task.id ])
    end

    it "filters tasks by period" do
      create(:task, due_date: Date.new(2026, 6, 1))
      first_matching_task = create(:task, due_date: Date.new(2026, 6, 10))
      second_matching_task = create(:task, due_date: Date.new(2026, 6, 20))
      create(:task, due_date: Date.new(2026, 7, 1))

      get "/api/v1/tasks", params: { from: "2026-06-10", to: "2026-06-20" }

      expect(response).to have_http_status(:ok)
      expect(response_json.pluck("id")).to eq([ first_matching_task.id, second_matching_task.id ])
    end

    it "filters tasks by statuses" do
      pending_task = create(:task, status: :pending)
      done_task = create(:task, status: :done)
      create(:task, status: :cancelled)

      get "/api/v1/tasks", params: { statuses: %w[pending done] }

      expect(response).to have_http_status(:ok)
      expect(response_json.pluck("id")).to contain_exactly(pending_task.id, done_task.id)
    end

    it "returns 422 for invalid date filters" do
      get "/api/v1/tasks", params: { due_date: "not-a-date" }

      expect(response).to have_http_status(422)
      expect(response_json["error"]).to include(
        "code" => "unprocessable_entity",
        "message" => "Invalid date filter"
      )
      expect(response_json["error"]["details"]).to eq("due_date" => "must be an ISO 8601 date")
    end

    it "returns 422 for invalid status filters" do
      get "/api/v1/tasks", params: { statuses: %w[pending archived] }

      expect(response).to have_http_status(422)
      expect(response_json["error"]).to include(
        "code" => "unprocessable_entity",
        "message" => "Invalid status filter"
      )
    end
  end

  describe "GET /api/v1/tasks/:id" do
    it "returns task details" do
      tag = create(:tag, name: "operations")
      task = create(
        :task,
        title: "Check lab results",
        description: "Review patient lab results",
        due_date: Date.new(2026, 6, 10),
        status: :in_progress
      )
      task.tags << tag

      get "/api/v1/tasks/#{task.id}"

      expect(response).to have_http_status(:ok)
      expect(response_json).to include(
        "id" => task.id,
        "title" => "Check lab results",
        "description" => "Review patient lab results",
        "due_date" => "2026-06-10",
        "status" => "in_progress"
      )
      expect(response_json["tags"]).to contain_exactly(
        include("id" => tag.id, "name" => "operations", "system" => false)
      )
    end

    it "returns 404 for missing tasks" do
      get "/api/v1/tasks/999999"

      expect(response).to have_http_status(:not_found)
      expect(response_json["error"]).to include(
        "code" => "not_found",
        "message" => "Task not found"
      )
    end
  end

  describe "POST /api/v1/tasks" do
    it "creates a task" do
      tag = create(:tag)

      post "/api/v1/tasks", params: {
        task: {
          title: "Prepare appointment",
          description: "Collect documents",
          due_date: "2026-06-10",
          status: "in_progress",
          tag_ids: [ tag.id ]
        }
      }, as: :json

      expect(response).to have_http_status(:created)
      expect(response_json).to include(
        "title" => "Prepare appointment",
        "description" => "Collect documents",
        "due_date" => "2026-06-10",
        "status" => "in_progress"
      )
      expect(response_json["tags"]).to contain_exactly(
        include("id" => tag.id, "name" => tag.name)
      )
    end

    it "uses pending as the default status" do
      post "/api/v1/tasks", params: {
        task: {
          title: "Default status task",
          due_date: "2026-06-10"
        }
      }, as: :json

      expect(response).to have_http_status(:created)
      expect(response_json["status"]).to eq("pending")
    end

    it "returns 422 for validation errors" do
      post "/api/v1/tasks", params: {
        task: {
          title: "",
          due_date: ""
        }
      }, as: :json

      expect(response).to have_http_status(422)
      expect(response_json["error"]).to include(
        "code" => "unprocessable_entity",
        "message" => "Validation failed"
      )
      expect(response_json["error"]["details"]).to include(
        "title" => [ "Title can't be blank" ],
        "due_date" => [ "Due date can't be blank" ]
      )
    end

    it "returns 422 for unknown tag ids" do
      post "/api/v1/tasks", params: {
        task: {
          title: "Task with missing tag",
          due_date: "2026-06-10",
          tag_ids: [ 999_999 ]
        }
      }, as: :json

      expect(response).to have_http_status(422)
      expect(response_json["error"]).to include(
        "code" => "unprocessable_entity",
        "message" => "Invalid tag ids"
      )
    end
  end

  describe "PATCH /api/v1/tasks/:id" do
    it "updates a task" do
      task = create(:task, status: :pending)
      tag = create(:tag)

      patch "/api/v1/tasks/#{task.id}", params: {
        task: {
          title: "Updated task",
          status: "done",
          tag_ids: [ tag.id ]
        }
      }, as: :json

      expect(response).to have_http_status(:ok)
      expect(response_json).to include(
        "id" => task.id,
        "title" => "Updated task",
        "status" => "done"
      )
      expect(response_json["tags"]).to contain_exactly(
        include("id" => tag.id, "name" => tag.name)
      )
    end

    it "returns 422 for invalid updates" do
      task = create(:task)

      patch "/api/v1/tasks/#{task.id}", params: {
        task: {
          due_date: ""
        }
      }, as: :json

      expect(response).to have_http_status(422)
      expect(response_json["error"]["details"]).to include(
        "due_date" => [ "Due date can't be blank" ]
      )
    end

    it "does not change tags when task update is invalid" do
      existing_tag = create(:tag, name: "existing")
      new_tag = create(:tag, name: "new")
      task = create(:task, tags: [ existing_tag ])

      patch "/api/v1/tasks/#{task.id}", params: {
        task: {
          due_date: "",
          tag_ids: [ new_tag.id ]
        }
      }, as: :json

      expect(response).to have_http_status(422)
      expect(task.reload.tags).to contain_exactly(existing_tag)
    end
  end

  describe "DELETE /api/v1/tasks/:id" do
    it "deletes a task" do
      task = create(:task)

      expect do
        delete "/api/v1/tasks/#{task.id}"
      end.to change(Task, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end
  end
end
