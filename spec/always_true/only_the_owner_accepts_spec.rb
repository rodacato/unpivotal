require "rails_helper"

RSpec.describe "N2: only the owner accepts" do
  let(:project) { create_project }
  let(:delivered) { take(add_story(project), "start", "finish", "deliver") }
  let(:chore) { take(add_story(project, type: "chore"), "start") }
  let(:release) { add_story(project, "Abrir a clientes", type: "release") }

  def everything = [ Story.order(:id).map(&:attributes), Event.count ]

  [ "agent", "import", "", nil ].each do |actor|
    it "refuses #{actor.inspect} for every type, and writes nothing" do
      ways = { delivered => "accept", release => "accept", chore => "finish" }
      before = everything

      ways.each do |story, step|
        expect(ChangeState.call(story, step:, actor:)).to eq(Refusal.new(:only_the_owner_accepts))
      end
      expect(everything).to eq(before)
    end
  end

  it "lets the owner accept all of them" do
    { delivered => "accept", release => "accept", chore => "finish" }.each do |story, step|
      expect(ChangeState.call(story, step:, actor: "owner")).to have_attributes(kind: "accepted", actor: "owner")
      expect(story.reload.state).to eq("accepted")
    end
  end

  it "does not bring an Accept back through an undo" do
    accepted = take(delivered, "accept")
    undone = UndoChange.call(accepted.events.last, actor: "owner", now: BoardHelper::THURSDAY)

    expect(UndoChange.call(undone, actor: "agent", now: BoardHelper::THURSDAY)).to eq(Refusal.new(:nothing_to_undo))
    expect(accepted.reload.state).to eq("delivered")
  end
end
