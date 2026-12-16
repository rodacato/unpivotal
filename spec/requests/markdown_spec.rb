require "rails_helper"

RSpec.describe "Markdown in a story", type: :request do
  let(:project) { create_project }
  let(:story) { add_story(project, "Repetir el último pedido", description: "**Está lista cuando:**\n- Un toque lo copia al carrito") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  it "shows a written description as markdown, with its field behind Editar" do
    get story_path(story)

    description = page.at_css("#description-text-#{story.id}")
    expect(description.at_css("strong").text).to eq("Está lista cuando:")
    expect(description.css("li").map(&:text)).to eq([ "Un toque lo copia al carrito" ])
    expect(page.at_css(".description-edit summary").text).to eq("Editar")
    expect(page.at_css(".description-edit #description-#{story.id}")["data-autosave-preview-value"]).to eq("#description-text-#{story.id}")
  end

  it "keeps the field in view while the description is empty" do
    empty = add_story(project, "Propina sugerida")
    get project_path(project, abiertas: empty.id)

    expect(page.at_css("#description-#{empty.id}")).to be_present
    expect(page.at_css("#open-#{empty.id} .description-edit")).to be_nil
  end

  it "answers a saved description with its markdown, so the text in view follows the field" do
    patch story_path(story), params: { field: "description", text: "_Ya no_ hace falta", was: story.description }.to_json,
                             headers: { "Content-Type" => "application/json", "Accept" => "application/json" }

    expect(response.parsed_body["html"]).to eq("<p><em>Ya no</em> hace falta</p>\n")
  end

  it "shows a note as markdown on the story, and only its words in the summary" do
    run(:WriteNote, story.id, body: "Falta el caso **agotado**", now: BoardHelper::THURSDAY - 1.day)
    get story_path(story)

    expect(page.at_css(".note-body strong").text).to eq("agotado")

    get summary_path
    expect(page.at_css(".row-note").text).to end_with("Falta el caso agotado")
  end
end
