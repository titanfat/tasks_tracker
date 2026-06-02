class TagPresenter
  def initialize(tag)
    @tag = tag
  end

  def as_json(*)
    {
      id: tag.id,
      name: tag.name,
      system: tag.system,
      created_at: tag.created_at&.iso8601,
      updated_at: tag.updated_at&.iso8601
    }
  end

  private

  attr_reader :tag
end
