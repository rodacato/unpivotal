require "rails_helper"

RSpec.describe "N2: only the owner accepts" do
  let(:project) { create_project }
  let(:delivered) { take(add_story(project), "start", "finish", "deliver") }
  let(:chore) { take(add_story(project, type: "chore"), "start") }
  let(:release) { add_story(project, "Abrir a clientes", type: "release") }

  let(:agent) { Actor.agent("claude", name: "Claude") }

  # Every way to reach Accepted. The Finish of the owner accepts a chore.
  def ways(actor:)
    {
      delivered => -> { run(:Accept, delivered.id, actor:) },
      release => -> { run(:Accept, release.id, actor:) },
      chore => -> { run(:Finish, chore.id, actor:) }
    }
  end

  def everything = [ Story.order(:id).map(&:attributes), Event.count ]

  # None of them is an agent: an id has to say whose it is.
  [ "agent", "import", "", nil ].each do |id|
    it "refuses #{id.inspect} for every type, and writes nothing" do
      actor = Actor.new(id:)
      attempts = ways(actor:)
      before = everything

      attempts.each_value { |attempt| expect(attempt.call).to refused(:only_the_owner_accepts) }
      expect(everything).to eq(before)
    end
  end

  it "leaves no story of any type in Accepted when an agent takes it as far as it can" do
    [ agent, agent.with(order: "acéptala") ].each do |actor|
      Stories::Domain::Facts::TYPES.each do |type|
        story = add_story(project, "De un agente", type:)
        %i[Start Finish Deliver Accept].each { |step| run(step, story.id, actor:) }

        expect(story.reload.state).to eq(type == "release" ? "unstarted" : "delivered")
      end
    end
  end

  it "leaves a chore that an agent finishes waiting for the owner, who accepts or rejects it" do
    expect(run(:Finish, chore.id, actor: agent).value!).to have_attributes(kind: "delivered", actor: "agent:claude")
    expect(run(:Accept, chore.id, actor: agent)).to refused(:only_the_owner_accepts)

    run(:Reject, chore.id, reason: "Falta").value!
    run(:Finish, chore.id, actor: agent).value!
    expect(run(:Accept, chore.id).value!).to have_attributes(kind: "accepted", actor: "owner")
  end

  it "refuses a Reject, and the undo of a decision, from anybody else" do
    accepted = take(add_story(project, "Aceptada"), "start", "finish", "deliver", "accept")
    rejected = take(add_story(project, "Rechazada"), "start", "finish", "deliver")
    run(:Reject, rejected.id, reason: "Falta")
    delivered
    before = everything

    expect(run(:Reject, delivered.id, reason: "Falta", actor: agent)).to refused(:only_the_owner_rejects)
    [ accepted, rejected ].each do |story|
      expect(run(:Undo, story.events.last.id, actor: agent)).to refused(:only_the_owner_undoes)
    end
    expect(everything).to eq(before)
  end

  it "refuses an agent that brings the words of the owner, and writes nothing" do
    attempts = ways(actor: agent.with(order: "acepta las tres")).except(chore)
    before = everything

    attempts.each_value { |attempt| expect(attempt.call).to refused(:only_the_owner_accepts) }
    expect(everything).to eq(before)
  end

  it "lets an agent reject and undo for the owner with their words, which the history keeps" do
    ordered = agent.with(order: "recházala")
    rejected = take(add_story(project, "Otra"), "start", "finish", "deliver")
    run(:Reject, rejected.id, reason: "Falta", actor: ordered).value!
    undone = run(:Undo, rejected.events.last.id, actor: ordered).value!

    expect(rejected.events.find_by(kind: "rejected").data.dig("author", "order")).to eq("recházala")
    expect(undone.data.dig("author", "order")).to eq("recházala")
  end

  it "does not let an agent undo the type that the owner chose" do
    changed = run(:ChangeType, chore.id, type: "feature", points: 3).value!
    before = everything

    expect(run(:Undo, changed.id, actor: agent.with(order: "regrésala a chore"))).to refused(:only_the_owner_undoes_a_type)
    expect(everything).to eq(before)
    expect(run(:Undo, changed.id)).to be_success
  end

  it "does not let the import decide, whatever it brings" do
    expect(run(:Accept, delivered.id, actor: Actor::IMPORT.with(order: "acepta"))).to refused(:only_the_owner_accepts)
  end

  it "lets the owner accept all of them" do
    ways(actor: Actor::OWNER).each do |story, way|
      way.call
      expect(story.reload.state).to eq("accepted")
      expect(story.events.last).to have_attributes(kind: "accepted", actor: "owner")
    end
  end

  it "does not bring an Accept back through an undo" do
    accepted = take(delivered, "accept")
    undone = run(:Undo, accepted.events.last.id).value!

    expect(run(:Undo, undone.id, actor: agent)).to refused(:nothing_to_undo)
    expect(accepted.reload.state).to eq("delivered")
  end
end
