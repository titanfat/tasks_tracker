require "rails_helper"

RSpec.describe "Api::V1::Tags", type: :request do
  def response_json
    JSON.parse(response.body)
  end

  def system_tag(name)
    Tag.find_by(name: name) || create(:tag, name: name, system: true)
  end

  describe "GET /api/v1/tags" do
    it "returns tags" do
      seeded_system_tag = system_tag("отчетность")
      regular_tag = create(:tag, name: "priority")

      get "/api/v1/tags"

      expect(response).to have_http_status(:ok)
      expect(response_json).to include(
        include("id" => seeded_system_tag.id, "name" => "отчетность", "system" => true),
        include("id" => regular_tag.id, "name" => "priority", "system" => false)
      )
    end
  end

  describe "POST /api/v1/tags" do
    it "creates a regular tag" do
      post "/api/v1/tags", params: {
        tag: {
          name: "urgent"
        }
      }, as: :json

      expect(response).to have_http_status(:created)
      expect(response_json).to include(
        "name" => "urgent",
        "system" => false
      )
    end

    it "returns 422 for invalid tags" do
      post "/api/v1/tags", params: {
        tag: {
          name: ""
        }
      }, as: :json

      expect(response).to have_http_status(422)
      expect(response_json["error"]).to include(
        "code" => "unprocessable_entity",
        "message" => "Validation failed"
      )
      expect(response_json["error"]["details"]).to include(
        "name" => [ "Name can't be blank" ]
      )
    end
  end

  describe "PATCH /api/v1/tags/:id" do
    it "updates a regular tag" do
      tag = create(:tag, name: "regular")

      patch "/api/v1/tags/#{tag.id}", params: {
        tag: {
          name: "changed"
        }
      }, as: :json

      expect(response).to have_http_status(:ok)
      expect(response_json).to include(
        "id" => tag.id,
        "name" => "changed"
      )
    end

    it "does not update system tags" do
      tag = system_tag("операции")

      patch "/api/v1/tags/#{tag.id}", params: {
        tag: {
          name: "changed"
        }
      }, as: :json

      expect(response).to have_http_status(422)
      expect(response_json["error"]["details"]).to include(
        "base" => [ "System tags cannot be changed" ]
      )
      expect(tag.reload.name).to eq("операции")
    end
  end

  describe "DELETE /api/v1/tags/:id" do
    it "deletes a regular tag" do
      tag = create(:tag)

      expect do
        delete "/api/v1/tags/#{tag.id}"
      end.to change(Tag, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it "does not delete system tags" do
      tag = system_tag("звонок")

      expect do
        delete "/api/v1/tags/#{tag.id}"
      end.not_to change(Tag, :count)

      expect(response).to have_http_status(422)
      expect(response_json["error"]["details"]).to include(
        "base" => [ "System tags cannot be deleted" ]
      )
    end
  end
end
