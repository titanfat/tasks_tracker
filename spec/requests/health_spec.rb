require "swagger_helper"

RSpec.describe "Healthcheck", type: :request do
  path "/up" do
    get "Application health status" do
      tags "Health"
      produces "text/html"

      response "200", "application is healthy" do
        run_test!
      end
    end
  end
end
