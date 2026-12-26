require "rails_helper"

RSpec.describe "The text that an agent replaced", type: :request do
  let(:story) { add_story(create_project, description: "Cobrar con la **tarjeta** guardada.\nSin pedir el CVV.") }
  let(:claude) { token_of(create_agent) }

  before do
    create_owner
    log_in
  end

  def agent_writes(**texts)
    version = use("read_story", token: claude, project: "Cafetería Nube", story: story.number).fetch(:text_version)
    use("edit_story", token: claude, project: "Cafetería Nube", story: story.number, text_version: version, model: "modelo-inventado", **texts)
  end

  def kept = page.css(".history .replaced-text")

  it "can be read whole in the history, as it was written" do
    agent_writes(description: "Cobrar.")
    get page_of(story)

    expect(kept.size).to eq(1)
    expect(kept.at_css(".replaced-text-body").text).to eq("Cobrar con la **tarjeta** guardada.\nSin pedir el CVV.")
    expect(kept.at_css(".replaced-text-body").inner_html).not_to include("<strong>")
  end

  it "comes back with its button, and what the agent wrote can come back too" do
    agent_writes(description: "Cobrar.")
    get page_of(story)
    press "Restaurar"

    expect(story.reload.description).to eq("Cobrar con la **tarjeta** guardada.\nSin pedir el CVV.")
    expect(page.at_css("#notice").text).to include("recuperó su texto anterior")
    expect(page.at_css(".history li").text).to include("Descripción anterior restaurada")

    press "Restaurar"
    expect(story.reload.description).to eq("Cobrar.")
  end

  it "keeps the title apart from the description" do
    agent_writes(title: "Pagar", description: "Cobrar.")
    get page_of(story)
    title = kept.find { |text| text.at_css(".replaced-text-body").text == "Pagar con tarjeta guardada" }
    press "Restaurar", inside: title

    expect(story.reload).to have_attributes(title: "Pagar con tarjeta guardada", description: "Cobrar.")
  end

  it "offers no button when the story already has that text" do
    agent_writes(description: "Cobrar.")
    get page_of(story)
    press "Restaurar"

    buttons = kept.map { |text| text.at_css("button")&.text }
    expect(buttons).to eq([ "Restaurar", nil ])
  end

  it "leaves open the text that was open, and not the one that takes its place, when a restore adds a line above" do
    agent_writes(description: "Cobrar.")
    get page_of(story)
    opened = kept.first["id"]
    press "Restaurar"

    expect(page.at_css("##{opened} .replaced-text-body").text).to start_with("Cobrar con la")
    expect(kept.first["id"]).not_to eq(opened)
  end

  it "loses nothing that the owner wrote after the page was drawn" do
    agent_writes(description: "Cobrar.")
    get page_of(story)
    old_page = page
    run(:EditText, story.id, field: "description", text: "Cobrar, y avisar.", was: "Cobrar.", now: Time.current)
    press "Restaurar", inside: old_page

    expect(story.replaced_texts.order(:id).last.body).to eq("Cobrar, y avisar.")
  end

  it "keeps nothing of what the owner writes over" do
    patch story_path(story), params: { field: "title", text: "Otro", was: story.title }

    expect(story.reload.title).to eq("Otro")
    expect(ReplacedText.count).to eq(0)
  end
end
