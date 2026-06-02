# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.2].define(version: 2026_06_02_000006) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "recurrence_rules", force: :cascade do |t|
    t.bigint "task_id", null: false
    t.string "kind", null: false
    t.integer "interval", default: 1, null: false
    t.integer "month_day"
    t.string "parity"
    t.jsonb "specific_dates", default: [], null: false
    t.date "starts_on", null: false
    t.date "ends_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kind"], name: "index_recurrence_rules_on_kind"
    t.index ["starts_on", "ends_on"], name: "index_recurrence_rules_on_starts_on_and_ends_on"
    t.index ["task_id"], name: "index_recurrence_rules_on_task_id", unique: true
    t.check_constraint "\"interval\" > 0", name: "recurrence_rules_interval_positive"
    t.check_constraint "ends_on IS NULL OR ends_on >= starts_on", name: "recurrence_rules_date_range"
    t.check_constraint "kind::text = ANY (ARRAY['daily'::character varying::text, 'monthly_day'::character varying::text, 'specific_dates'::character varying::text, 'day_parity'::character varying::text])", name: "recurrence_rules_kind_allowed"
    t.check_constraint "month_day IS NULL OR month_day >= 1 AND month_day <= 31", name: "recurrence_rules_month_day_range"
    t.check_constraint "parity IS NULL OR (parity::text = ANY (ARRAY['even'::character varying::text, 'odd'::character varying::text]))", name: "recurrence_rules_parity_allowed"
  end

  create_table "tags", force: :cascade do |t|
    t.string "name", null: false
    t.boolean "system", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_tags_on_lower_name", unique: true
    t.check_constraint "char_length(TRIM(BOTH FROM name)) > 0", name: "tags_name_not_blank"
  end

  create_table "task_occurrences", force: :cascade do |t|
    t.bigint "task_id", null: false
    t.date "occurrence_date", null: false
    t.integer "status", default: 0, null: false
    t.boolean "detached", default: false, null: false
    t.string "title"
    t.text "description"
    t.date "due_date"
    t.boolean "cancelled", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["occurrence_date"], name: "index_task_occurrences_on_occurrence_date"
    t.index ["status"], name: "index_task_occurrences_on_status"
    t.index ["task_id", "occurrence_date"], name: "index_task_occurrences_on_task_id_and_occurrence_date", unique: true
    t.index ["task_id"], name: "index_task_occurrences_on_task_id"
    t.check_constraint "status = ANY (ARRAY[0, 1, 2, 3])", name: "task_occurrences_status_allowed"
  end

  create_table "task_tags", force: :cascade do |t|
    t.bigint "task_id", null: false
    t.bigint "tag_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["tag_id", "task_id"], name: "index_task_tags_on_tag_id_and_task_id"
    t.index ["tag_id"], name: "index_task_tags_on_tag_id"
    t.index ["task_id", "tag_id"], name: "index_task_tags_on_task_id_and_tag_id", unique: true
    t.index ["task_id"], name: "index_task_tags_on_task_id"
  end

  create_table "tasks", force: :cascade do |t|
    t.string "title", null: false
    t.text "description"
    t.date "due_date", null: false
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["due_date"], name: "index_tasks_on_due_date"
    t.index ["status"], name: "index_tasks_on_status"
    t.check_constraint "status = ANY (ARRAY[0, 1, 2, 3])", name: "tasks_status_allowed"
  end

  add_foreign_key "recurrence_rules", "tasks"
  add_foreign_key "task_occurrences", "tasks"
  add_foreign_key "task_tags", "tags"
  add_foreign_key "task_tags", "tasks"
end
