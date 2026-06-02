class HomeController < ApplicationController
  def index
    render json: {
      service: "Medical Task Tracker",
      status: "ok",
      endpoints: {
        healthcheck: rails_health_check_path,
        swagger: "/api-docs"
      }
    }
  end
end
