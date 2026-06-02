module Api
  module V1
    class TaskOccurrencesController < BaseController
      before_action :set_task
      before_action :set_occurrence_date

      def update
        occurrence = find_or_initialize_occurrence
        occurrence.assign_attributes(occurrence_attributes)

        if occurrence.save
          render json: TaskOccurrencePresenter.new(materialized_occurrence(occurrence), task: @task).as_json
        else
          render_validation_error(occurrence)
        end
      end

      private

      def set_task
        @task = Task.includes(:tags, :recurrence_rule).find(params[:task_id])
      end

      def set_occurrence_date
        @occurrence_date = Date.iso8601(params[:date])
      rescue Date::Error, TypeError
        raise InvalidDateError.new(:date)
      end

      def find_or_initialize_occurrence
        raise ActiveRecord::RecordNotFound.new("TaskOccurrence not found", "TaskOccurrence") unless occurrence_exists?

        @task.task_occurrences.find_or_initialize_by(occurrence_date: @occurrence_date)
      end

      def occurrence_exists?
        RecurringTasks::OccurrenceBuilder
          .new(from: @occurrence_date, to: @occurrence_date, scope: Task.where(id: @task.id))
          .call
          .any?
      end

      def occurrence_attributes
        attributes = permitted_occurrence_params.to_h.symbolize_keys
        detached_fields = attributes.slice(:title, :description, :due_date)
        attributes[:detached] = true if detached_fields.any?
        attributes[:due_date] ||= @occurrence_date if attributes[:detached]
        attributes
      end

      def permitted_occurrence_params
        if params[:occurrence].present?
          params.require(:occurrence).permit(:status, :cancelled, :title, :description, :due_date)
        else
          params.permit(:status, :cancelled, :title, :description, :due_date)
        end
      end

      def materialized_occurrence(occurrence)
        RecurringTasks::OccurrenceBuilder
          .new(from: occurrence.occurrence_date, to: occurrence.occurrence_date, scope: Task.where(id: @task.id))
          .call
          .first
      end
    end
  end
end
