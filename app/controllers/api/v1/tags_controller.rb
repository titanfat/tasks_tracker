module Api
  module V1
    class TagsController < BaseController
      before_action :set_tag, only: %i[update destroy]

      def index
        tags = Tag.order(system: :desc, name: :asc)
        render json: tags.map { |tag| TagPresenter.new(tag).as_json }
      end

      def create
        tag = Tag.new(tag_params)

        if tag.save
          render json: TagPresenter.new(tag).as_json, status: :created
        else
          render_validation_error(tag)
        end
      end

      def update
        if @tag.update(tag_params)
          render json: TagPresenter.new(@tag).as_json
        else
          render_validation_error(@tag)
        end
      end

      def destroy
        if @tag.destroy
          head :no_content
        else
          render_validation_error(@tag)
        end
      end

      private

      def set_tag
        @tag = Tag.find(params[:id])
      end

      def tag_params
        params.require(:tag).permit(:name)
      end
    end
  end
end
