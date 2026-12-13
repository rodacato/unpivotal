require "domain_helper"

RSpec.describe Stories::Domain::Lists do
  let(:lists) { described_class.new(icebox: [ 1, 2 ], backlog: [ 3, 4, 5 ]) }

  def story(id, list) = Stories::Domain::Facts.new(id:, list:)

  it "puts a story at the top, at the end or after another, and takes it out of where it was" do
    expect(lists.put(story(1, "backlog"), :top)).to have_attributes(icebox: [ 2 ], backlog: [ 1, 3, 4, 5 ])
    expect(lists.put(story(1, "backlog"), :end).backlog).to eq([ 3, 4, 5, 1 ])
    expect(lists.put(story(5, "backlog"), 3).backlog).to eq([ 3, 5, 4 ])
  end

  it "names the stories before another, the closest first" do
    expect(lists.before(story(5, "backlog"))).to eq([ 4, 3 ])
    expect(lists.before(story(3, "backlog"))).to eq([])
  end
end
