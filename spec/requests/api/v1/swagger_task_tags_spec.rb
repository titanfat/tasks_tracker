require "swagger_helper"

RSpec.describe "API V1 Task Tags", type: :request do
  path "/api/v1/tasks/{task_id}/tags/{tag_id}" do
    parameter name: :task_id, in: :path, type: :integer
    parameter name: :tag_id, in: :path, type: :integer

    post "Attach tag to task" do
      tags "Task Tags"
      produces "application/json"

      response "201", "tag attached" do
        schema "$ref" => "#/components/schemas/Task"

        let(:task_id) { create(:task).id }
        let(:tag_id) { create(:tag).id }

        run_test!
      end

      response "404", "task or tag not found" do
        schema "$ref" => "#/components/schemas/ErrorResponse"

        let(:task_id) { 999_999 }
        let(:tag_id) { create(:tag).id }

        run_test!
      end
    end

    delete "Detach tag from task" do
      tags "Task Tags"
      produces "application/json"

      response "200", "tag detached" do
        schema "$ref" => "#/components/schemas/Task"

        let!(:task_tag) { create(:task_tag) }
        let(:task_id) { task_tag.task_id }
        let(:tag_id) { task_tag.tag_id }

        run_test!
      end

      response "404", "task tag link not found" do
        schema "$ref" => "#/components/schemas/ErrorResponse"

        let(:task_id) { create(:task).id }
        let(:tag_id) { create(:tag).id }

        run_test!
      end
    end
  end
end
