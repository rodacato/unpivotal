require "rails_helper"

RSpec.describe "Markdown in a story", type: :request do
  let(:project) { create_project }
  let(:story) { add_story(project, "Repetir el último pedido", description: "**Está lista cuando:**\n- Un toque lo copia al carrito") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  it "shows a written description as markdown, with Editar beside its heading and its field in the same block" do
    get page_of(story)

    description = page.at_css("#description-text-#{story.id}")
    expect(description.at_css("strong").text).to eq("Está lista cuando:")
    expect(description.css("li").map(&:text)).to eq([ "Un toque lo copia al carrito" ])
    expect(page.css(".description summary > *").map(&:text)).to eq([ "Descripción", "Editar", "Listo" ])
    field = page.at_css(".description details #description-#{story.id}")
    expect(field["data-autosave-preview-value"]).to eq("#description-text-#{story.id}")
    expect(field["data-action"]).to include("keydown->description#escape")
  end

  it "keeps the field in view while the description is empty, with no Editar" do
    empty = add_story(project, "Propina sugerida")
    get project_path(project, open: empty.id)

    expect(page.at_css("#open-#{empty.id} #description-#{empty.id}")).to be_present
    expect(page.at_css("#open-#{empty.id} .description")).to be_nil
  end

  it "gives the story open in its panel the same block as its page" do
    get project_path(project, open: story.id)

    expect(page.at_css("#open-#{story.id} .description summary h4").text).to eq("Descripción")
    expect(page.at_css("#open-#{story.id} #description-text-#{story.id} strong").text).to eq("Está lista cuando:")
  end

  it "answers a saved description with its markdown, so the text in view follows the field" do
    patch story_path(story), params: { field: "description", text: "_Ya no_ hace falta", was: story.description }.to_json,
                             headers: { "Content-Type" => "application/json", "Accept" => "application/json" }

    expect(response.parsed_body["html"]).to eq("<p><em>Ya no</em> hace falta</p>\n")
  end

  it "shows a note as markdown on the story, and only its words in the summary" do
    run(:WriteNote, story.id, body: "Falta el caso **agotado**", now: BoardHelper::THURSDAY - 1.day)
    get page_of(story)

    expect(page.at_css(".note-body strong").text).to eq("agotado")

    get summary_path
    expect(page.at_css(".row-note").text).to end_with("Falta el caso agotado")
  end

  it "answers a saved description that is nested too deep with its text as written, and still opens the story" do
    nested = "#{">" * 500} a"
    patch story_path(story), params: { field: "description", text: nested, was: story.description }.to_json,
                             headers: { "Content-Type" => "application/json", "Accept" => "application/json" }

    expect(response).to have_http_status(:ok)
    expect(Nokogiri::HTML5.fragment(response.parsed_body["html"]).text).to eq(nested)

    get page_of(story)
    expect(page.at_css("#description-text-#{story.id}").text).to eq(nested)
  end

  it "shows a note that is nested too deep as written, on the story and in the summary" do
    nested = "#{">" * 500} a"
    run(:WriteNote, story.id, body: nested, now: BoardHelper::THURSDAY - 1.day)
    get page_of(story)

    expect(page.at_css(".note-body").text).to eq(nested)

    get summary_path
    expect(page.at_css(".row-note").text).to end_with(nested)
  end
end
