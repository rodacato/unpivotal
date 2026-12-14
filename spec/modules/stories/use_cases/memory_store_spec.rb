require "domain_helper"

RSpec.describe MemoryStore do
  it_behaves_like "a story store" do
    let(:store) { described_class.new(Stories::Domain::Facts.new(id: 142, state: "delivered", list: "current", estimate: 3)) }
    let(:project_id) { 1 }
    let(:id) { 142 }
  end
end
