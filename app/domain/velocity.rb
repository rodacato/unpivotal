# Points a project gets accepted per iteration: the mean of the closed ones that count, the last three at most.
Velocity = Data.define(:points, :weeks, :idle) do
  # points_by_week is keyed by the Monday of each week; skipped holds the Mondays that do not count.
  def self.calculate(starting:, project_began_on:, today:, points_by_week:, skipped: [])
    counted = counted_weeks(project_began_on:, today:, skipped:).last(3).map { |monday| points_by_week.fetch(monday, 0) }
    return new(points: starting, weeks: 0, idle: false) if counted.empty?

    new(points: [ counted.sum / counted.size, 1 ].max, weeks: counted.size, idle: counted.size == 3 && counted.all?(&:zero?))
  end

  def still_starting = weeks.zero?

  # Fewer than three weeks count, so one unusual week weighs more than it will.
  def still_settling = weeks.between?(1, 2)

  # The closed weeks after the partial first one, without those that are skipped.
  def self.counted_weeks(project_began_on:, today:, skipped:)
    second_week = Iteration.monday_of(project_began_on) + 7
    (second_week...Iteration.monday_of(today)).step(7).to_a - skipped
  end

  private_class_method :counted_weeks
end
