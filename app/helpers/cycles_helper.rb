module CyclesHelper
  MINUTE = 60
  HOUR = 60 * MINUTE
  DAY = 24 * HOUR

  # Minutes under an hour, hours under two days, and days after that, with one decimal at most.
  def duration_text(seconds)
    return "—" if seconds.nil?
    return "< 1 min" if seconds < MINUTE
    return "#{(seconds / MINUTE).round} min" if seconds < HOUR
    return "#{one_decimal(seconds.fdiv(HOUR))} h" if seconds < 2 * DAY

    "#{one_decimal(seconds.fdiv(DAY))} d"
  end

  # How wide a bar is next to the longest of its column, in percent. A duration that exists is never drawn empty.
  def bar_width(seconds, longest)
    return 0 if seconds.nil? || longest.nil? || longest.zero?

    [ (seconds * 100.0 / longest).round, 2 ].max
  end

  private

  def one_decimal(number)
    rounded = number.round(1)
    rounded == rounded.to_i ? rounded.to_i.to_s : rounded.to_s
  end
end
