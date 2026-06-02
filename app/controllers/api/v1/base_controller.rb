module Api
  module V1
    class BaseController < ApplicationController
      class InvalidTagIdsError < StandardError
        attr_reader :details

        def initialize(missing_ids)
          super("Invalid tag ids")
          @details = { tag_ids: "not found: #{missing_ids.join(', ')}" }
        end
      end

      class InvalidFilterError < StandardError
        attr_reader :details

        def initialize(message, details = {})
          super(message)
          @details = details
        end
      end

      class InvalidDateError < StandardError
        attr_reader :details

        def initialize(param_name)
          super("Invalid date")
          @details = { param_name => "must be an ISO 8601 date" }
        end
      end

      protect_from_forgery with: :null_session

      rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
      rescue_from ActionController::ParameterMissing, with: :render_parameter_missing
      rescue_from InvalidTagIdsError, with: :render_tag_ids_error
      rescue_from InvalidDateError, with: :render_date_error
      rescue_from InvalidFilterError, with: :render_filter_error

      private

      def render_not_found(exception)
        render json: {
          error: {
            code: "not_found",
            message: exception.model ? "#{exception.model} not found" : "Resource not found",
            details: {}
          }
        }, status: :not_found
      end

      def render_validation_error(record)
        render json: {
          error: {
            code: "unprocessable_entity",
            message: "Validation failed",
            details: validation_error_details(record)
          }
        }, status: :unprocessable_entity
      end

      def render_parameter_missing(exception)
        render json: {
          error: {
            code: "unprocessable_entity",
            message: "Required parameter is missing",
            details: {
              exception.param => "is required"
            }
          }
        }, status: :unprocessable_entity
      end

      def render_tag_ids_error(exception)
        render json: {
          error: {
            code: "unprocessable_entity",
            message: exception.message,
            details: exception.details
          }
        }, status: :unprocessable_entity
      end

      def render_date_error(exception)
        render json: {
          error: {
            code: "unprocessable_entity",
            message: exception.message,
            details: exception.details
          }
        }, status: :unprocessable_entity
      end

      def render_filter_error(exception)
        render json: {
          error: {
            code: "unprocessable_entity",
            message: exception.message,
            details: exception.details
          }
        }, status: :unprocessable_entity
      end

      def validation_error_details(record)
        details = record.errors.to_hash(true)

        if record.respond_to?(:recurrence_rule) && record.recurrence_rule&.errors&.any?
          record.recurrence_rule.errors.to_hash(true).each do |attribute, messages|
            details["recurrence_rule.#{attribute}"] = messages
          end
        end

        details
      end
    end
  end
end
