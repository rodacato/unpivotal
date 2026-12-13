# What every adapter of Stories::Ports::Store does. Needs store, and id: the number of a delivered story.
RSpec.shared_examples "a story store" do
  let(:now) { Time.new(2026, 12, 10, 10) }

  def change(&rule) = store.change_story(id, actor: "owner", now:, &rule)

  def story_now
    seen = nil
    change { |story| (seen = story) && Stories::Domain::Refusal.new(:only_looking) }
    seen
  end

  it "gives the rule the story as it is" do
    expect(story_now).to have_attributes(id:, state: "delivered")
  end

  it "saves the change and answers with its event" do
    event = change { |story| Stories::Domain::Change.new(story: story.with(state: "started"), event: "rejected") }

    expect(event).to have_attributes(kind: "rejected", actor: "owner", created_at: now)
    expect(story_now.state).to eq("started")
  end

  it "saves nothing when the rule refuses, and answers with the refusal" do
    expect(change { Stories::Domain::Refusal.new(:wrong_state) }).to eq(Stories::Domain::Refusal.new(:wrong_state))
    expect(story_now.state).to eq("delivered")
  end

  it "saves nothing when the rule breaks" do
    expect { change { raise "broken" } }.to raise_error("broken")
    expect(story_now.state).to eq("delivered")
  end
end
