module Api
  module V1
    class TasksController < BaseController
      include TaskFilters

      before_action :set_task, only: %i[show update destroy]

      def index
        return render_window if params[:from].present? && params[:to].present?

        tasks = apply_filters(Task.includes(:tags, :recurrence_rule)).order(:due_date, :id)
        render json: tasks.map { |task| TaskPresenter.new(task).as_json }
      end

      def show
        render json: TaskPresenter.new(@task).as_json
      end

      def create
        attributes = task_params
        task = nil

        Task.transaction do
          task = Task.new(attributes.except(:tag_ids, :recurrence_rule))
          assign_tags(task, attributes[:tag_ids]) if attributes.key?(:tag_ids)
          task.build_recurrence_rule(attributes[:recurrence_rule]) if attributes[:recurrence_rule].present?
          raise ActiveRecord::Rollback unless task.save
        end

        if task.persisted?
          render json: TaskPresenter.new(task).as_json, status: :created
        else
          render_validation_error(task)
        end
      end

      def update
        attributes = task_params

        Task.transaction do
          @task.assign_attributes(attributes.except(:tag_ids, :recurrence_rule))
          assign_tags(@task, attributes[:tag_ids]) if attributes.key?(:tag_ids)
          raise ActiveRecord::Rollback unless @task.save
        end

        if @task.errors.any?
          render_validation_error(@task)
        else
          render json: TaskPresenter.new(@task.reload).as_json
        end
      end

      def destroy
        @task.destroy!
        head :no_content
      end

      private

      def set_task
        @task = Task.includes(:tags, :recurrence_rule).find(params[:id])
      end

      def task_params
        params.require(:task).permit(
          :title,
          :description,
          :due_date,
          :status,
          tag_ids: [],
          recurrence_rule: [
            :kind,
            :interval,
            :month_day,
            :parity,
            :starts_on,
            :ends_on,
            { specific_dates: [] }
          ]
        )
      end

      def assign_tags(task, tag_ids)
        ids = Array(tag_ids).reject(&:blank?).map(&:to_i).uniq
        tags = Tag.where(id: ids)
        missing_ids = ids - tags.pluck(:id)

        raise InvalidTagIdsError.new(missing_ids) if missing_ids.any?

        task.tags = tags
      end

      def render_window
        from = parse_date_param(:from)
        to = parse_date_param(:to)
        raise InvalidFilterError.new("Invalid date range", from: "must be on or before to") if from > to

        ordinary_tasks = window_tasks(from, to)
        occurrences = window_occurrences(from, to)
        items = ordinary_tasks + occurrences

        render json: items.sort_by { |item| item_sort_key(item) }
      end

      def window_tasks(from, to)
        scope = Task
                .left_outer_joins(:recurrence_rule)
                .where(recurrence_rules: { id: nil })
                .includes(:tags, :recurrence_rule)
                .where(due_date: from..to)

        scope = scope.where(status: statuses_filter) if params[:statuses].present?

        scope.order(:due_date, :id).map { |task| TaskPresenter.new(task).as_json }
      end

      def window_occurrences(from, to)
        occurrences = RecurringTasks::OccurrenceBuilder.new(from: from, to: to).call
        statuses = statuses_filter if params[:statuses].present?
        occurrences = occurrences.select { |occurrence| statuses.include?(occurrence.status) } if statuses.present?

        tasks_by_id = Task.includes(:tags, :recurrence_rule).where(id: occurrences.map(&:task_id)).index_by(&:id)
        occurrences.map do |occurrence|
          TaskOccurrencePresenter.new(occurrence, task: tasks_by_id.fetch(occurrence.task_id)).as_json
        end
      end

      def item_sort_key(item)
        date = item[:type] == "task_occurrence" ? item[:occurrence_date] : item[:due_date]
        [ date, item[:task_id] || item[:id], item[:type] ]
      end
    end
  end
end
