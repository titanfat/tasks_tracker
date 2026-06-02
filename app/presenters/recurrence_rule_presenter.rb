class RecurrenceRulePresenter
  def initialize(recurrence_rule)
    @recurrence_rule = recurrence_rule
  end

  def as_json(*)
    return nil if recurrence_rule.blank?

    {
      id: recurrence_rule.id,
      kind: recurrence_rule.kind,
      interval: recurrence_rule.interval,
      month_day: recurrence_rule.month_day,
      parity: recurrence_rule.parity,
      specific_dates: recurrence_rule.specific_dates,
      starts_on: recurrence_rule.starts_on&.iso8601,
      ends_on: recurrence_rule.ends_on&.iso8601
    }
  end

  private

  attr_reader :recurrence_rule
end
