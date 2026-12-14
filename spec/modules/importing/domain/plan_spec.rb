require "domain_helper"

RSpec.describe Importing::Domain::Plan do
  def item(title, stage, type: "bug", rank: 0) = Importing::Domain::Item.new(title:, stage:, type:, rank:)
  def titles(items) = items.map(&:title)

  it "sends what was in progress to Current, the closest to done first, and what was ready to the Backlog" do
    plan = described_class.of([ item("A", "ready"), item("B", "started"), item("C", "delivered"), item("D", "idea"), item("E", "finished") ])

    expect(titles(plan.current)).to eq(%w[C E B])
    expect(titles(plan.backlog)).to eq(%w[A])
    expect(titles(plan.icebox)).to eq(%w[D])
    expect(plan).to have_attributes(size: 5, waiting_for_points: 0)
  end

  it "keeps every feature in the Icebox, with those that only need points on top" do
    plan = described_class.of([ item("A", "idea", type: "feature"), item("B", "started", type: "feature"), item("C", "ready", type: "feature") ])

    expect(plan.current + plan.backlog).to be_empty
    expect(titles(plan.icebox)).to eq(%w[B C A])
    expect(plan.waiting_for_points).to eq(2)
  end

  it "orders one stage by rank, and then as it came" do
    plan = described_class.of([ item("A", "idea", rank: 9), item("B", "idea", rank: 1), item("C", "idea", rank: 9) ])

    expect(titles(plan.icebox)).to eq(%w[B A C])
  end

  it "leaves out what was done, and counts it" do
    expect(described_class.of([ item("A", "done"), item("B", "idea") ])).to have_attributes(size: 1, done: 1)
  end

  it "never takes a chore past Started, because finishing it would accept it" do
    expect(described_class.steps_to(item("A", "delivered", type: "chore"))).to eq(%w[start])
    expect(described_class.steps_to(item("A", "delivered"))).to eq(%w[start finish deliver])
    expect(described_class.steps_to(item("A", "ready"))).to eq([])
  end
end
