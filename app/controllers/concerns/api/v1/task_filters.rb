module Api
  module V1
    module TaskFilters
      extend ActiveSupport::Concern

      private

      def apply_filters(scope)
        scope = scope.where(due_date: parse_date_param(:due_date)) if params[:due_date].present?
        scope = scope.where("due_date >= ?", parse_date_param(:from)) if params[:from].present?
        scope = scope.where("due_date <= ?", parse_date_param(:to)) if params[:to].present?
        scope = scope.where(status: statuses_filter) if params[:statuses].present?
        scope
      end

      def parse_date_param(name)
        Date.iso8601(params[name])
      rescue Date::Error, TypeError
        raise BaseController::InvalidFilterError.new("Invalid date filter", name => "must be an ISO 8601 date")
      end

      def statuses_filter
        statuses = Array(params[:statuses]).reject(&:blank?)
        invalid_statuses = statuses - Task.statuses.keys

        return statuses if invalid_statuses.empty?

        raise BaseController::InvalidFilterError.new(
          "Invalid status filter",
          statuses: "allowed values are: #{Task.statuses.keys.join(', ')}"
        )
      end
    end
  end
end
