require "rails_helper"

RSpec.describe "N2: only the owner accepts" do
  let(:project) { create_project }
  let(:delivered) { take(add_story(project), "start", "finish", "deliver") }
  let(:chore) { take(add_story(project, type: "chore"), "start") }
  let(:release) { add_story(project, "Abrir a clientes", type: "release") }

  # Every way to reach Accepted. Finish accepts a chore.
  def ways(actor:)
    {
      delivered => -> { accept_story(delivered, actor:) },
      release => -> { accept_story(release, actor:) },
      chore => -> { ChangeState.call(chore, step: "finish", actor:) }
    }
  end

  def everything = [ Story.order(:id).map(&:attributes), Event.count ]

  [ "agent", "import", "", nil ].each do |actor|
    it "refuses #{actor.inspect} for every type, and writes nothing" do
      attempts = ways(actor:)
      before = everything
      refusal = Stories::Domain::Refusal.new(:only_the_owner_accepts)

      attempts.each_value do |attempt|
        expect(attempt.call).to eq(refusal).or eq(Dry::Monads::Failure(refusal))
      end
      expect(everything).to eq(before)
    end
  end

  it "lets the owner accept all of them" do
    ways(actor: "owner").each do |story, way|
      way.call
      expect(story.reload.state).to eq("accepted")
      expect(story.events.last).to have_attributes(kind: "accepted", actor: "owner")
    end
  end

  it "does not bring an Accept back through an undo" do
    accepted = take(delivered, "accept")
    undone = UndoChange.call(accepted.events.last, actor: "owner", now: BoardHelper::THURSDAY)

    expect(UndoChange.call(undone, actor: "agent", now: BoardHelper::THURSDAY)).to eq(Stories::Domain::Refusal.new(:nothing_to_undo))
    expect(accepted.reload.state).to eq("delivered")
  end
end
