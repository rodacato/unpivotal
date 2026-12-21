require "domain_helper"

RSpec.describe Stories::Domain::Lists do
  let(:lists) { described_class.new(icebox: [ 1, 2 ], backlog: [ 3, 4, 5 ]) }

  def story(id, list) = Stories::Domain::Facts.new(id:, list:)

  it "puts a story at the top, at the end or after another, and takes it out of where it was" do
    expect(lists.put(story(1, "backlog"), :top)).to have_attributes(icebox: [ 2 ], backlog: [ 1, 3, 4, 5 ])
    expect(lists.put(story(1, "backlog"), :end).backlog).to eq([ 3, 4, 5, 1 ])
    expect(lists.put(story(5, "backlog"), 3).backlog).to eq([ 3, 5, 4 ])
  end

  describe "in Current, ordered by state" do
    # 10 accepted, 11 and 12 delivered, 13 finished, 14 started, 15 and 16 unstarted.
    let(:current) do
      described_class.new(current: (10..16).to_a,
                          states: { 10 => "accepted", 11 => "delivered", 12 => "delivered", 13 => "finished", 14 => "started", 15 => "unstarted", 16 => "unstarted" })
    end

    def in_current(id, state) = Stories::Domain::Facts.new(id:, list: "current", state:)

    it "puts a story at the end of its new state, below the others in it" do
      expect(current.put(in_current(16, "delivered"), :end).current).to eq([ 10, 11, 12, 16, 13, 14, 15 ])
    end

    it "puts one at the top of its state, below what comes before it" do
      expect(current.put(in_current(15, "started"), :top).current).to eq([ 10, 11, 12, 13, 15, 14, 16 ])
    end

    it "keeps a place asked for inside its state, and takes none outside it" do
      expect(current.put(in_current(12, "delivered"), 10).current).to eq([ 10, 12, 11, 13, 14, 15, 16 ])
      expect(current.put(in_current(16, "unstarted"), 10).current).to eq([ 10, 11, 12, 13, 14, 16, 15 ])
      expect(current.put(in_current(11, "delivered"), 15).current).to eq([ 10, 12, 11, 13, 14, 15, 16 ])
    end

    it "remembers the new state, so the next story finds its group" do
      moved = current.put(in_current(15, "finished"), :end)
      expect(moved.put(in_current(16, "finished"), :end).current).to eq([ 10, 11, 12, 13, 15, 16, 14 ])
    end

    it "leaves the Backlog in the order asked for" do
      expect(lists.put(story(1, "backlog"), 4).backlog).to eq([ 3, 4, 1, 5 ])
    end
  end

  it "names the stories before another, the closest first" do
    expect(lists.before(story(5, "backlog"))).to eq([ 4, 3 ])
    expect(lists.before(story(3, "backlog"))).to eq([])
  end
end
