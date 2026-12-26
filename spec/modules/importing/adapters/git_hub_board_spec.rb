require "rails_helper"

RSpec.describe Importing::Adapters::GitHubBoard do
  def read(text) = described_class.new.read(text)
  def item(...) = read(github_board(github_item(...))).value!.items.first
  def refused(reason, **details) = eq(Dry::Monads::Failure(Importing::Domain::Refusal.new(reason:, details:)))

  it "says the states and the kinds of the board in our words" do
    stages = { "Done" => "done", "In progress" => "started", "Ready" => "ready", "Blocked" => "ready", "Researching" => "idea", nil => "idea" }
    stages.each { |status, stage| expect(item("Uno", status:).stage).to eq(stage) }

    { "Bug" => "bug", "Debt" => "chore", "Feature" => "feature", nil => "feature" }.each { |kind, type| expect(item("Uno", kind:).type).to eq(type) }
  end

  it "keeps the body, and under it what has no place of its own" do
    read = item("Uno", status: "Ready", priority: "P1", area: "Backend", labels: %w[api pagos],
                content: { type: "Issue", body: "## Qué falta", url: "https://github.com/x/y/issues/1" })

    expect(read.description).to eq("## Qué falta\n\nDe GitHub · https://github.com/x/y/issues/1 · Ready · Priority: P1 · Area: Backend · Labels: api, pagos")
    expect(read.rank).to eq(1)
  end

  it "counts the pull requests apart, and names the states that it does not know" do
    board = read(github_board(github_item("Uno", status: "Algún día"), github_item("Dos", content: { type: "PullRequest" }))).value!

    expect(board).to have_attributes(pull_requests: 1, unknown: [ "Algún día" ])
    expect(board.items.map(&:stage)).to eq([ "idea" ])
  end

  it "drops the null characters, which the database cannot keep" do
    read = item("U\u0000no", content: { body: "a\u0000b" })

    expect([ read.title, read.description ].join).not_to include("\u0000")
    expect(read.title).to eq("Uno")
  end

  it "refuses a file that gh cut at its limit" do
    expect(read(github_board(github_item("Uno"), total: 104))).to refused(:cut_short, count: 1, total: 104)
  end

  it "says which item is wrong" do
    expect(read(github_board(github_item("Uno"), github_item(" ")))).to refused(:item_is_wrong, number: 2)
    expect(read(github_board(github_item("Uno"), { title: "Dos" }))).to refused(:item_is_wrong, number: 2)
    expect(read(JSON.generate(items: [ github_item("Uno"), "Dos" ]))).to refused(:item_is_wrong, number: 2)
  end

  it "refuses what is not a board" do
    expect(read("hola")).to refused(:not_json)
    expect(read("\xFF\xFE{")).to refused(:not_json)
    expect(read(github_board(github_item("Menú")).encode("ISO-8859-1"))).to refused(:not_json)
    [ "[]", "3", "{}", '{"items":3}' ].each { |text| expect(read(text)).to refused(:not_a_board) }
    expect(read(github_board)).to refused(:empty_board)
  end

  it "takes a priority that the board keeps as a number" do
    ranks = [ -1, 1.2, 1.8, 200, nil ].map { |priority| item("Uno", priority:).rank }
    expect(ranks).to eq(ranks.sort)
    expect(ranks.uniq.size).to eq(5)
  end

  it "keeps the numbers, the milestone and the iteration that the board knew" do
    read = item("Uno", status: "Ready", estimate: 5, milestone: { title: "Lanzamiento", dueOn: "2027-01-01T00:00:00Z" }, sprint: { title: "Sprint 9", duration: 14 })

    expect(read.description).to end_with("Ready · Estimate: 5 · Milestone: Lanzamiento · Sprint: Sprint 9")
  end
end
