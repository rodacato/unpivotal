# Points a project gets accepted per iteration: the mean of its last three closed ones.
Velocity = Data.define(:points, :still_includes_starting, :idle) do
  # points_by_week is keyed by the Monday of each week; skipped holds the Mondays that do not count.
  def self.calculate(starting:, project_began_on:, today:, points_by_week:, skipped: [])
    second_week = Iteration.monday_of(project_began_on) + 7
    this_week = Iteration.monday_of(today)
    closed = (second_week...this_week).step(7).to_a - skipped
    counted = closed.last(3).map { |monday| points_by_week.fetch(monday, 0) }
    missing = 3 - counted.size

    new(
      points: [ (counted.sum + missing * starting) / 3, 1 ].max,
      still_includes_starting: missing.positive?,
      idle: missing.zero? && counted.all?(&:zero?)
    )
  end
end
