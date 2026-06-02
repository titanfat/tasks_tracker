class CreateTags < ActiveRecord::Migration[7.2]
  def change
    create_table :tags do |t|
      t.string :name, null: false
      t.boolean :system, null: false, default: false

      t.timestamps
    end

    add_index :tags, "lower(name)", unique: true, name: "index_tags_on_lower_name"
    add_check_constraint :tags, "char_length(trim(name)) > 0", name: "tags_name_not_blank"
  end
end
