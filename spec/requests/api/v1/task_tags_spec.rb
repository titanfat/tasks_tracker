require "rails_helper"

RSpec.describe "Api::V1::TaskTags", type: :request do
  def response_json
    JSON.parse(response.body)
  end

  describe "POST /api/v1/tasks/:task_id/tags/:tag_id" do
    it "attaches a tag to a task" do
      task = create(:task)
      tag = create(:tag, name: "urgent")

      post "/api/v1/tasks/#{task.id}/tags/#{tag.id}"

      expect(response).to have_http_status(:created)
      expect(response_json["tags"]).to contain_exactly(
        include("id" => tag.id, "name" => "urgent")
      )
    end

    it "is idempotent for existing task tag links" do
      task = create(:task)
      tag = create(:tag)
      create(:task_tag, task: task, tag: tag)

      expect do
        post "/api/v1/tasks/#{task.id}/tags/#{tag.id}"
      end.not_to change(TaskTag, :count)

      expect(response).to have_http_status(:created)
    end

    it "returns 404 for missing tasks" do
      tag = create(:tag)

      post "/api/v1/tasks/999999/tags/#{tag.id}"

      expect(response).to have_http_status(:not_found)
      expect(response_json["error"]).to include(
        "code" => "not_found",
        "message" => "Task not found"
      )
    end

    it "returns 404 for missing tags" do
      task = create(:task)

      post "/api/v1/tasks/#{task.id}/tags/999999"

      expect(response).to have_http_status(:not_found)
      expect(response_json["error"]).to include(
        "code" => "not_found",
        "message" => "Tag not found"
      )
    end
  end

  describe "DELETE /api/v1/tasks/:task_id/tags/:tag_id" do
    it "detaches a tag from a task" do
      task = create(:task)
      tag = create(:tag)
      create(:task_tag, task: task, tag: tag)

      expect do
        delete "/api/v1/tasks/#{task.id}/tags/#{tag.id}"
      end.to change(TaskTag, :count).by(-1)

      expect(response).to have_http_status(:ok)
      expect(response_json["tags"]).to be_empty
    end

    it "returns 404 for missing task tag links" do
      task = create(:task)
      tag = create(:tag)

      delete "/api/v1/tasks/#{task.id}/tags/#{tag.id}"

      expect(response).to have_http_status(:not_found)
      expect(response_json["error"]).to include(
        "code" => "not_found"
      )
    end
  end
end
