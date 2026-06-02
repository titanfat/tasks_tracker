class RecurrenceRule < ApplicationRecord
  belongs_to :task

  enum :kind, {
    daily: "daily",
    monthly_day: "monthly_day",
    specific_dates: "specific_dates",
    day_parity: "day_parity"
  }, validate: true

  enum :parity, {
    even: "even",
    odd: "odd"
  }, prefix: true, validate: { allow_nil: true }

  validates :interval, numericality: { only_integer: true, greater_than: 0 }
  validates :starts_on, presence: true
  validates :month_day,
            numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 31 },
            allow_nil: true
  validate :ends_on_is_not_before_starts_on
  validate :kind_specific_fields
  validate :specific_dates_are_valid

  private

  def ends_on_is_not_before_starts_on
    return if starts_on.blank? || ends_on.blank? || ends_on >= starts_on

    errors.add(:ends_on, "must be on or after starts_on")
  end

  def kind_specific_fields
    case kind
    when "monthly_day"
      errors.add(:month_day, "is required for monthly_day recurrence") if month_day.blank?
    when "specific_dates"
      errors.add(:specific_dates, "must contain at least one date") if normalized_specific_dates.empty?
    when "day_parity"
      errors.add(:parity, "is required for day_parity recurrence") if parity.blank?
    end
  end

  def specific_dates_are_valid
    Array(specific_dates).each { |date| parse_specific_date(date) }
  rescue Date::Error, TypeError
    errors.add(:specific_dates, "must contain ISO 8601 dates")
  end

  def normalized_specific_dates
    Array(specific_dates).filter_map do |date|
      parse_specific_date(date)
    rescue Date::Error, TypeError
      nil
    end
  end

  def parse_specific_date(date)
    return date if date.is_a?(Date)

    Date.iso8601(date.to_s)
  end
end
