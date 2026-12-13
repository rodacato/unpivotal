# A week from Monday to Sunday. The first one is the week in which the project began.
Iteration = Data.define(:number, :starts_on) do
  def self.monday_of(date)
    date - (date.cwday - 1)
  end

  def self.on(date, project_began_on:)
    monday = monday_of(date)
    new(number: (monday - monday_of(project_began_on)).to_i / 7 + 1, starts_on: monday)
  end

  def ends_on
    starts_on + 6
  end

  def later(weeks)
    with(number: number + weeks, starts_on: starts_on + weeks * 7)
  end
end
