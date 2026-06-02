module Api
  module V1
    class TaskTagsController < BaseController
      before_action :set_task
      before_action :set_tag

      def create
        task_tag = @task.task_tags.find_or_initialize_by(tag: @tag)

        if task_tag.save
          render json: TaskPresenter.new(@task.reload).as_json, status: :created
        else
          render_validation_error(task_tag)
        end
      end

      def destroy
        task_tag = @task.task_tags.find_by!(tag: @tag)
        task_tag.destroy!

        render json: TaskPresenter.new(@task.reload).as_json
      end

      private

      def set_task
        @task = Task.find(params[:task_id])
      end

      def set_tag
        @tag = Tag.find(params[:tag_id])
      end
    end
  end
end
