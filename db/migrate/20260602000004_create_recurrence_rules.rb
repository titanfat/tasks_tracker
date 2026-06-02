class CreateRecurrenceRules < ActiveRecord::Migration[7.2]
  def change
    create_table :recurrence_rules do |t|
      t.references :task, null: false, foreign_key: true, index: { unique: true }
      t.string :kind, null: false
      t.integer :interval, null: false, default: 1
      t.integer :month_day
      t.string :parity
      t.jsonb :specific_dates, null: false, default: []
      t.date :starts_on, null: false
      t.date :ends_on

      t.timestamps
    end

    add_index :recurrence_rules, :kind
    add_index :recurrence_rules, %i[starts_on ends_on]
    add_check_constraint :recurrence_rules, "interval > 0", name: "recurrence_rules_interval_positive"
    add_check_constraint :recurrence_rules, "month_day IS NULL OR month_day BETWEEN 1 AND 31",
                         name: "recurrence_rules_month_day_range"
    add_check_constraint :recurrence_rules, "ends_on IS NULL OR ends_on >= starts_on",
                         name: "recurrence_rules_date_range"
    add_check_constraint :recurrence_rules,
                         "kind IN ('daily', 'monthly_day', 'specific_dates', 'day_parity')",
                         name: "recurrence_rules_kind_allowed"
    add_check_constraint :recurrence_rules, "parity IS NULL OR parity IN ('even', 'odd')",
                         name: "recurrence_rules_parity_allowed"
  end
end
