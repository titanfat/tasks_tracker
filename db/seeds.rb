Tag::SYSTEM_NAMES.each do |name|
  tag = Tag.find_or_initialize_by(name: name)
  tag.system = true
  tag.save!
end
