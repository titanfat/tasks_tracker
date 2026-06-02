class CreateTasks < ActiveRecord::Migration[7.2]
  def change
    create_table :tasks do |t|
      t.string :title, null: false
      t.text :description
      t.date :due_date, null: false
      t.integer :status, null: false, default: 0

      t.timestamps
    end

    add_index :tasks, :due_date
    add_index :tasks, :status
  end
end
