require "domain_helper"

RSpec.describe Iteration do
  let(:thursday) { Date.new(2026, 12, 10) }

  it "runs from Monday to Sunday" do
    iteration = described_class.on(thursday, project_began_on: thursday)

    expect(iteration.starts_on).to eq(Date.new(2026, 12, 7))
    expect(iteration.ends_on).to eq(Date.new(2026, 12, 13))
  end

  it "is the first one during the whole week in which the project began" do
    sunday = Date.new(2026, 12, 13)

    expect(described_class.on(sunday, project_began_on: thursday).number).to eq(1)
    expect(described_class.on(sunday + 1, project_began_on: thursday).number).to eq(2)
  end

  it "keeps counting across the end of the year" do
    iteration = described_class.on(thursday, project_began_on: Date.new(2026, 9, 8)).later(3)

    expect(iteration.number).to eq(17)
    expect(iteration.starts_on).to eq(Date.new(2026, 12, 28))
    expect(iteration.ends_on).to eq(Date.new(2027, 1, 3))
  end
end
