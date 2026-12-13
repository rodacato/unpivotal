require "domain_helper"

RSpec.describe Stories::UseCases::Accept do
  include Dry::Monads[:result]

  let(:store) { MemoryStore.new(Stories::Domain::Facts.new(id: 142, state: "delivered", estimate: 3)) }
  let(:clock) { FixedClock.new(now: Time.new(2026, 12, 10, 18, 40)) }
  let(:accept) { described_class.new(store:, clock:) }

  it "accepts a delivered story today, and succeeds with its event" do
    expect(accept.call(142, actor: "owner")).to eq(Success(store.events.last))
    expect(store.events.map(&:kind)).to eq([ "accepted" ])
    expect(store.find(142)).to have_attributes(state: "accepted", accepted_on: Date.new(2026, 12, 10))
  end

  it "fails with the reason when the rules say no" do
    expect(accept.call(142, actor: "agent")).to eq(Failure(Stories::Domain::Refusal.new(:only_the_owner_accepts)))
    expect(store.events).to be_empty
  end

  it "fails the second time" do
    accept.call(142, actor: "owner")

    expect(accept.call(142, actor: "owner")).to eq(Failure(Stories::Domain::Refusal.new(:wrong_state)))
  end

  it_behaves_like "a story store" do
    let(:id) { 142 }
  end
end
