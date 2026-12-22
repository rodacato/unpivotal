require "domain_helper"

RSpec.describe Stories::Domain::Texts do
  let(:now) { Time.new(2026, 12, 10, 10) }

  def refused(reason) = eq(Stories::Domain::Refusal.new(reason))

  def edit(text, saved: "uno", was: saved, field: "description", last_told: nil, actor: Actor::OWNER)
    described_class.edit(saved, field:, text:, was:, last_told:, actor:, now:)
  end

  def told_by(actor, at: now) = MemoryStore::Event.new(id: 1, story_id: 1, kind: "edited", data: JSON.parse(JSON.generate(actor.author)), actor: actor.id, created_at: at)

  it "tells the edits of 30 minutes once" do
    expect(edit("dos", last_told: told_by(Actor::OWNER, at: now - 30 * 60)).told).to be(false)
    expect(edit("dos", last_told: told_by(Actor::OWNER, at: now - 30 * 60 - 1)).told).to be(true)
  end

  it "tells again an edit of another author, or of an agent that changed its role or its model" do
    claude = Actor.agent("claude", name: "Claude", role: "review", model: "uno")
    last_told = told_by(claude)

    expect(edit("dos", last_told:, actor: claude).told).to be(false)
    [ Actor::OWNER, Actor.agent("codex", name: "Codex"), claude.with(model: "dos"), claude.with(role: nil) ].each do |actor|
      expect(edit("dos", last_told:, actor:).told).to be(true)
    end
  end

  it "has nothing to tell when the text is the same, even if the writer began from another" do
    expect(edit("uno", was: "cero")).to have_attributes(text: "uno", told: false)
  end

  it "refuses to replace a text that the writer did not see" do
    expect(edit("mío", was: "cero")).to refused(:changed_elsewhere)
    expect(described_class.correct_note("uno", false, body: "mío", was: "cero")).to refused(:changed_elsewhere)
  end

  it "tells a note that only began or stopped being a lesson, and keeps the mark when nobody says" do
    correct = ->(**change) { described_class.correct_note("uno", true, body: "uno", was: "uno", **change) }

    expect(correct.(lesson: false)).to have_attributes(text: "uno", lesson: false, told: true)
    expect(correct.()).to have_attributes(lesson: true, told: false)
  end

  it "compares without minding the line breaks of a form" do
    expect(edit("c", saved: "a\nb", was: "a\r\nb").text).to eq("c")
  end

  it "accepts no title or note made of spaces" do
    expect(edit("\u00A0 ", field: "title")).to refused(:title_missing)
    expect(described_class.note("\u00A0\n")).to refused(:note_missing)
  end

  it "takes a title of 250 characters, a description and a note of 20,000, and refuses one more" do
    expect(edit("a" * 250, field: "title").text.length).to eq(250)
    expect(edit("a" * 251, field: "title")).to refused(:title_too_long)
    expect(edit("a" * 20_000, field: "description").text.length).to eq(20_000)
    expect(edit("a" * 20_001, field: "description")).to refused(:description_too_long)
    expect(described_class.note("a" * 20_000).text.length).to eq(20_000)
    expect(described_class.note("a" * 20_001)).to refused(:note_too_long)
  end

  it "measures a note after taking away the spaces at its ends" do
    expect(described_class.note("#{"a" * 20_000}\n\n  ").text.length).to eq(20_000)
  end

  it "lets a note saved longer than the limit be marked as a lesson, and refuses to change its text without shortening it" do
    long = "a" * 30_000

    expect(described_class.correct_note(long, false, body: long, was: long, lesson: true)).to have_attributes(text: long, lesson: true, told: true)
    expect(described_class.correct_note(long, false, body: "#{long}b", was: long)).to refused(:note_too_long)
  end

  it "leaves alone a description saved longer than the limit, until it changes" do
    long = "a" * 30_000

    expect(edit(long, saved: long, was: long, field: "description")).to have_attributes(text: long, told: false)
    expect(edit("#{long}b", saved: long, was: long, field: "description")).to refused(:description_too_long)
  end

  it "keeps the result of a review, and takes no result that it does not know" do
    expect(described_class.note("Revisé el PR 12.", review: "fails").review).to eq("fails")
    expect(described_class.note("Revisé el PR 12.", review: "approved")).to refused(:unknown_review)
  end
end
