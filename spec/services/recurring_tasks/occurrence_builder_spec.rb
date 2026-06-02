require "rails_helper"

RSpec.describe RecurringTasks::OccurrenceBuilder do
  describe "#call" do
    it "generates daily occurrences for every n-th day inside the requested window" do
      task = create(:task, title: "Daily task", status: :pending)
      create(:recurrence_rule, task: task, kind: :daily, interval: 2, starts_on: Date.new(2026, 6, 1))

      occurrences = described_class.new(from: Date.new(2026, 6, 1), to: Date.new(2026, 6, 7)).call

      expect(occurrences.map(&:occurrence_date)).to eq(
        [
          Date.new(2026, 6, 1),
          Date.new(2026, 6, 3),
          Date.new(2026, 6, 5),
          Date.new(2026, 6, 7)
        ]
      )
      expect(occurrences).to all(have_attributes(task_id: task.id, persisted: false, status: "pending"))
    end

    it "generates monthly_day occurrences and skips months without the configured day" do
      task = create(:task)
      create(
        :recurrence_rule,
        :monthly_day,
        task: task,
        month_day: 31,
        starts_on: Date.new(2026, 1, 1)
      )

      occurrences = described_class.new(from: "2026-01-01", to: "2026-04-30").call

      expect(occurrences.map(&:occurrence_date)).to eq(
        [
          Date.new(2026, 1, 31),
          Date.new(2026, 3, 31)
        ]
      )
    end

    it "generates only configured specific dates inside the window" do
      task = create(:task)
      create(
        :recurrence_rule,
        :specific_dates,
        task: task,
        starts_on: Date.new(2026, 6, 1),
        specific_dates: %w[2026-05-30 2026-06-03 2026-06-10 2026-07-01]
      )

      occurrences = described_class.new(from: Date.new(2026, 6, 1), to: Date.new(2026, 6, 30)).call

      expect(occurrences.map(&:occurrence_date)).to eq(
        [
          Date.new(2026, 6, 3),
          Date.new(2026, 6, 10)
        ]
      )
    end

    it "generates day_parity occurrences for even or odd days of month" do
      task = create(:task)
      create(
        :recurrence_rule,
        :day_parity,
        task: task,
        parity: :even,
        starts_on: Date.new(2026, 6, 1)
      )

      occurrences = described_class.new(from: Date.new(2026, 6, 1), to: Date.new(2026, 6, 6)).call

      expect(occurrences.map(&:occurrence_date)).to eq(
        [
          Date.new(2026, 6, 2),
          Date.new(2026, 6, 4),
          Date.new(2026, 6, 6)
        ]
      )
    end

    it "uses saved task_occurrence state only for the changed occurrence date" do
      task = create(:task, title: "Base title", description: "Base description", status: :pending)
      create(:recurrence_rule, task: task, kind: :daily, interval: 1, starts_on: Date.new(2026, 6, 1))
      saved_occurrence = create(
        :task_occurrence,
        task: task,
        occurrence_date: Date.new(2026, 6, 2),
        status: :done,
        detached: true,
        title: "Detached title",
        description: "Detached description",
        due_date: Date.new(2026, 6, 5)
      )

      occurrences = described_class.new(from: Date.new(2026, 6, 1), to: Date.new(2026, 6, 3)).call

      expect(occurrences).to contain_exactly(
        have_attributes(
          occurrence_date: Date.new(2026, 6, 1),
          status: "pending",
          title: "Base title",
          due_date: Date.new(2026, 6, 1),
          persisted: false,
          task_occurrence_id: nil
        ),
        have_attributes(
          occurrence_date: Date.new(2026, 6, 2),
          status: "done",
          title: "Detached title",
          description: "Detached description",
          due_date: Date.new(2026, 6, 5),
          persisted: true,
          task_occurrence_id: saved_occurrence.id
        ),
        have_attributes(
          occurrence_date: Date.new(2026, 6, 3),
          status: "pending",
          title: "Base title",
          due_date: Date.new(2026, 6, 3),
          persisted: false,
          task_occurrence_id: nil
        )
      )
    end

    it "does not create task_occurrence records for virtual occurrences" do
      task = create(:task)
      create(:recurrence_rule, task: task, kind: :daily, interval: 1, starts_on: Date.new(2026, 6, 1))

      expect do
        described_class.new(from: Date.new(2026, 6, 1), to: Date.new(2026, 6, 30)).call
      end.not_to change(TaskOccurrence, :count)
    end

    it "respects recurrence start and end dates" do
      task = create(:task)
      create(
        :recurrence_rule,
        task: task,
        kind: :daily,
        interval: 1,
        starts_on: Date.new(2026, 6, 10),
        ends_on: Date.new(2026, 6, 12)
      )

      occurrences = described_class.new(from: Date.new(2026, 6, 1), to: Date.new(2026, 6, 30)).call

      expect(occurrences.map(&:occurrence_date)).to eq(
        [
          Date.new(2026, 6, 10),
          Date.new(2026, 6, 11),
          Date.new(2026, 6, 12)
        ]
      )
    end
  end
end
