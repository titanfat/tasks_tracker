require "rails_helper"

RSpec.configure do |config|
  config.openapi_root = Rails.root.join("swagger").to_s

  config.openapi_specs = {
    "v1/swagger.yaml" => {
      openapi: "3.0.3",
      info: {
        title: "Medical Task Tracker API",
        version: "v1"
      },
      paths: {},
      components: {
        schemas: {
          ErrorResponse: {
            type: :object,
            required: %w[error],
            properties: {
              error: {
                type: :object,
                required: %w[code message details],
                properties: {
                  code: { type: :string, example: "unprocessable_entity" },
                  message: { type: :string, example: "Validation failed" },
                  details: {
                    type: :object,
                    additionalProperties: true,
                    example: { title: [ "Title can't be blank" ] }
                  }
                }
              }
            }
          },
          Tag: {
            type: :object,
            required: %w[id name system created_at updated_at],
            properties: {
              id: { type: :integer, example: 1 },
              name: { type: :string, example: "операции" },
              system: { type: :boolean, example: true },
              created_at: { type: :string, format: "date-time" },
              updated_at: { type: :string, format: "date-time" }
            }
          },
          RecurrenceRule: {
            type: :object,
            required: %w[id kind interval starts_on],
            properties: {
              id: { type: :integer, example: 1 },
              kind: {
                type: :string,
                enum: %w[daily monthly_day specific_dates day_parity],
                example: "daily"
              },
              interval: { type: :integer, minimum: 1, example: 1 },
              month_day: { type: :integer, minimum: 1, maximum: 31, nullable: true, example: 15 },
              parity: { type: :string, enum: %w[even odd], nullable: true, example: "even" },
              specific_dates: {
                type: :array,
                items: { type: :string, format: :date },
                example: %w[2026-06-03 2026-06-10]
              },
              starts_on: { type: :string, format: :date, example: "2026-06-01" },
              ends_on: { type: :string, format: :date, nullable: true, example: "2026-12-31" }
            }
          },
          Task: {
            type: :object,
            required: %w[id type title due_date status recurring tags created_at updated_at],
            properties: {
              id: { type: :integer, example: 1 },
              type: { type: :string, example: "task" },
              title: { type: :string, example: "Check patient status" },
              description: { type: :string, nullable: true, example: "Review medical records" },
              due_date: { type: :string, format: :date, example: "2026-06-02" },
              status: {
                type: :string,
                enum: %w[pending in_progress done cancelled],
                example: "pending"
              },
              recurring: { type: :boolean, example: false },
              recurrence_rule: {
                nullable: true,
                oneOf: [
                  { "$ref" => "#/components/schemas/RecurrenceRule" }
                ]
              },
              tags: {
                type: :array,
                items: { "$ref" => "#/components/schemas/Tag" }
              },
              created_at: { type: :string, format: "date-time" },
              updated_at: { type: :string, format: "date-time" }
            }
          },
          TaskOccurrence: {
            type: :object,
            required: %w[type task_id occurrence_date title due_date status detached cancelled persisted tags],
            properties: {
              id: { type: :integer, nullable: true, example: 10 },
              type: { type: :string, example: "task_occurrence" },
              task_id: { type: :integer, example: 1 },
              occurrence_date: { type: :string, format: :date, example: "2026-06-02" },
              title: { type: :string, example: "Check patient status" },
              description: { type: :string, nullable: true, example: "Review medical records" },
              due_date: { type: :string, format: :date, example: "2026-06-02" },
              status: {
                type: :string,
                enum: %w[pending in_progress done cancelled],
                example: "done"
              },
              detached: { type: :boolean, example: false },
              cancelled: { type: :boolean, example: false },
              persisted: { type: :boolean, example: true },
              tags: {
                type: :array,
                items: { "$ref" => "#/components/schemas/Tag" }
              }
            }
          },
          TaskCreateRequest: {
            type: :object,
            required: %w[task],
            properties: {
              task: {
                type: :object,
                required: %w[title due_date],
                properties: {
                  title: { type: :string, example: "Check patient status" },
                  description: { type: :string, nullable: true, example: "Review medical records" },
                  due_date: { type: :string, format: :date, example: "2026-06-02" },
                  status: {
                    type: :string,
                    enum: %w[pending in_progress done cancelled],
                    example: "pending"
                  },
                  tag_ids: {
                    type: :array,
                    items: { type: :integer },
                    example: [ 1, 2 ]
                  },
                  recurrence_rule: {
                    type: :object,
                    nullable: true,
                    properties: {
                      kind: {
                        type: :string,
                        enum: %w[daily monthly_day specific_dates day_parity],
                        example: "daily"
                      },
                      interval: { type: :integer, minimum: 1, example: 1 },
                      month_day: { type: :integer, minimum: 1, maximum: 31, nullable: true, example: 15 },
                      parity: { type: :string, enum: %w[even odd], nullable: true, example: "even" },
                      specific_dates: {
                        type: :array,
                        items: { type: :string, format: :date },
                        example: %w[2026-06-03 2026-06-10]
                      },
                      starts_on: { type: :string, format: :date, example: "2026-06-01" },
                      ends_on: { type: :string, format: :date, nullable: true, example: "2026-12-31" }
                    }
                  }
                }
              }
            }
          },
          TaskUpdateRequest: {
            type: :object,
            required: %w[task],
            properties: {
              task: {
                type: :object,
                properties: {
                  title: { type: :string, example: "Updated title" },
                  description: { type: :string, nullable: true, example: "Updated description" },
                  due_date: { type: :string, format: :date, example: "2026-06-03" },
                  status: {
                    type: :string,
                    enum: %w[pending in_progress done cancelled],
                    example: "done"
                  },
                  tag_ids: {
                    type: :array,
                    items: { type: :integer },
                    example: [ 1, 2 ]
                  }
                }
              }
            }
          }
        }
      },
      servers: [
        {
          url: "http://localhost:3000",
          description: "Local development server"
        }
      ]
    }
  }

  config.openapi_format = :yaml
end
