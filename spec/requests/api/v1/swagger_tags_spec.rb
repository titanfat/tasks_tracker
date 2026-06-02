require "swagger_helper"

RSpec.describe "API V1 Tags", type: :request do
  path "/api/v1/tags" do
    get "List tags" do
      tags "Tags"
      produces "application/json"

      response "200", "tags found" do
        schema type: :array, items: { "$ref" => "#/components/schemas/Tag" }

        before { create(:tag, name: "urgent") }

        run_test!
      end
    end

    post "Create tag" do
      tags "Tags"
      consumes "application/json"
      produces "application/json"
      parameter name: :payload, in: :body, schema: {
        type: :object,
        required: %w[tag],
        properties: {
          tag: {
            type: :object,
            required: %w[name],
            properties: {
              name: { type: :string, example: "urgent" }
            }
          }
        }
      }

      response "201", "tag created" do
        schema "$ref" => "#/components/schemas/Tag"

        let(:payload) { { tag: { name: "urgent" } } }

        run_test!
      end

      response "422", "validation failed" do
        schema "$ref" => "#/components/schemas/ErrorResponse"

        let(:payload) { { tag: { name: "" } } }

        run_test!
      end
    end
  end

  path "/api/v1/tags/{id}" do
    parameter name: :id, in: :path, type: :integer

    patch "Update tag" do
      tags "Tags"
      consumes "application/json"
      produces "application/json"
      parameter name: :payload, in: :body, schema: {
        type: :object,
        required: %w[tag],
        properties: {
          tag: {
            type: :object,
            properties: {
              name: { type: :string, example: "updated" }
            }
          }
        }
      }

      response "200", "tag updated" do
        schema "$ref" => "#/components/schemas/Tag"

        let(:id) { create(:tag, name: "regular").id }
        let(:payload) { { tag: { name: "updated" } } }

        run_test!
      end

      response "422", "system tag cannot be updated" do
        schema "$ref" => "#/components/schemas/ErrorResponse"

        let(:id) { create(:tag, name: "операции", system: true).id }
        let(:payload) { { tag: { name: "updated" } } }

        run_test!
      end
    end

    delete "Delete tag" do
      tags "Tags"
      produces "application/json"

      response "204", "tag deleted" do
        let(:id) { create(:tag).id }

        run_test!
      end

      response "422", "system tag cannot be deleted" do
        schema "$ref" => "#/components/schemas/ErrorResponse"

        let(:id) { create(:tag, name: "звонок", system: true).id }

        run_test!
      end
    end
  end
end
