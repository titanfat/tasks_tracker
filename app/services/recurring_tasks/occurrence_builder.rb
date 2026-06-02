module RecurringTasks
  class OccurrenceBuilder
    def initialize(from:, to:, scope: Task.all)
      @from = normalize_date(from)
      @to = normalize_date(to)
      @scope = scope

      raise ArgumentError, "from must be on or before to" if @from > @to
    end

    def call
      recurring_tasks.flat_map do |task|
        dates_for(task.recurrence_rule).map do |date|
          build_occurrence(task, date, overrides.dig(task.id, date))
        end
      end.sort_by { |occurrence| [ occurrence.occurrence_date, occurrence.task_id ] }
    end

    private

    attr_reader :from, :to, :scope

    def recurring_tasks
      @recurring_tasks ||= scope.joins(:recurrence_rule).includes(:recurrence_rule).to_a
    end

    def overrides
      @overrides ||= TaskOccurrence
                     .where(task_id: recurring_tasks.map(&:id), occurrence_date: from..to)
                     .index_by { |occurrence| [ occurrence.task_id, occurrence.occurrence_date ] }
                     .each_with_object({}) do |((task_id, date), occurrence), result|
                       result[task_id] ||= {}
                       result[task_id][date] = occurrence
                     end
    end

    def dates_for(rule)
      window_start = [ from, rule.starts_on ].max
      window_end = [ to, rule.ends_on ].compact.min

      return [] if window_start > window_end

      case rule.kind
      when "daily"
        daily_dates(rule, window_start, window_end)
      when "monthly_day"
        monthly_day_dates(rule, window_start, window_end)
      when "specific_dates"
        specific_dates(rule, window_start, window_end)
      when "day_parity"
        day_parity_dates(rule, window_start, window_end)
      else
        []
      end
    end

    def daily_dates(rule, window_start, window_end)
      offset = (window_start - rule.starts_on).to_i
      days_until_first = offset.modulo(rule.interval)
      first_date = window_start + days_until_first.days

      every_n_days(first_date, window_end, rule.interval)
    end

    def monthly_day_dates(rule, window_start, window_end)
      month_cursor = Date.new(rule.starts_on.year, rule.starts_on.month, 1)
      last_month = Date.new(window_end.year, window_end.month, 1)
      dates = []
      month_index = 0

      while month_cursor <= last_month
        if month_index.modulo(rule.interval).zero?
          date = safe_date(month_cursor.year, month_cursor.month, rule.month_day)
          dates << date if date.present? && date.between?(window_start, window_end)
        end

        month_cursor = month_cursor.next_month
        month_index += 1
      end

      dates
    end

    def specific_dates(rule, window_start, window_end)
      Array(rule.specific_dates).filter_map do |date|
        parsed_date = normalize_date(date)
        parsed_date if parsed_date.between?(window_start, window_end)
      end.uniq.sort
    end

    def day_parity_dates(rule, window_start, window_end)
      (window_start..window_end).select do |date|
        parity_matches?(date, rule.parity)
      end
    end

    def every_n_days(first_date, window_end, interval)
      dates = []
      cursor = first_date

      while cursor <= window_end
        dates << cursor
        cursor += interval.days
      end

      dates
    end

    def build_occurrence(task, date, override)
      if override.present?
        persisted_occurrence(task, override)
      else
        virtual_occurrence(task, date)
      end
    end

    def persisted_occurrence(task, override)
      Occurrence.new(
        task_id: task.id,
        occurrence_date: override.occurrence_date,
        status: override.status,
        detached: override.detached,
        title: override.title.presence || task.title,
        description: override.description.presence || task.description,
        due_date: override.due_date || override.occurrence_date,
        cancelled: override.cancelled,
        persisted: true,
        task_occurrence_id: override.id
      )
    end

    def virtual_occurrence(task, date)
      Occurrence.new(
        task_id: task.id,
        occurrence_date: date,
        status: task.status,
        detached: false,
        title: task.title,
        description: task.description,
        due_date: date,
        cancelled: false,
        persisted: false,
        task_occurrence_id: nil
      )
    end

    def normalize_date(value)
      return value if value.is_a?(Date)

      Date.iso8601(value.to_s)
    end

    def safe_date(year, month, day)
      Date.new(year, month, day)
    rescue Date::Error
      nil
    end

    def parity_matches?(date, parity)
      parity == "even" ? date.day.even? : date.day.odd?
    end
  end
end
