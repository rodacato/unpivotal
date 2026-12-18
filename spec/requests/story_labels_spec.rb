require "rails_helper"

RSpec.describe "The labels of a story", type: :request do
  let(:cafe) { create_project(starting_velocity: 8) }
  let(:other) { create_project(name: "Mis pendientes", space: "Empleo") }
  let!(:story) { add_story(cafe, "Pagar con tarjeta guardada") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def label(text, from: story_path(story))
    get from
    submit(page.at_css("#label-add-#{story.id}"), { name: text })
  end

  def chips = page.css(".labels .chip").map { |chip| chip.text.squish.delete_suffix(" ×") }
  def row_labels(id) = page.css("#story-#{id} .row-label").map(&:text)
  def history = page.css(".history li > span").map { |line| line.text.squish }

  it "has a field always there after the chips, sent with Enter, and a × on each chip" do
    label("pagos")

    labels = page.at_css(".labels")
    expect(labels.element_children.map(&:name)).to eq(%w[span form])
    expect(labels.at_css(".label-form").css("details, [type=submit]")).to be_empty
    expect(labels.at_css(".label-field")["placeholder"]).to eq("Agregar etiqueta")
    expect(labels.at_css(".chip-remove")["aria-label"]).to eq("Quitar la etiqueta pagos")
  end

  it "adds a label in small letters, keeps it once, and the history tells it" do
    label("  Necesita   DISEÑO ")
    label("necesita diseño")

    expect(chips).to eq([ "necesita diseño" ])
    expect(history.first).to eq("Etiqueta: necesita diseño")
    expect(story.events.where(kind: "label_added").count).to eq(1)
  end

  it "says why a label cannot be written, and adds nothing" do
    label("pagos, cobros")

    expect(notice).to include("Una etiqueta va sin comas, dos puntos ni comillas.")
    expect(Label.count).to eq(0)
  end

  it "takes a label away, and the label goes when no story has it" do
    kept = add_story(cafe, "Propina sugerida")
    run(:AddLabel, kept.id, text: "pagos")
    run(:AddLabel, story.id, text: "pagos")
    run(:AddLabel, story.id, text: "inicio")
    2.times do
      get story_path(story)
      form = page.at_css(".chip form")
      submit(form, form.css("input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] })
    end

    expect(chips).to be_empty
    expect(history.first(2)).to contain_exactly("Sin la etiqueta pagos", "Sin la etiqueta inicio")
    expect(cafe.labels.map(&:name)).to eq([ "pagos" ])
  end

  it "suggests the labels of its own project only" do
    run(:AddLabel, add_story(cafe, "Propina").id, text: "pagos")
    run(:AddLabel, add_story(other, "Contrato").id, text: "legal")
    get story_path(story)

    expect(page.css("#labels-of-#{story.id} option").map { |option| option["value"] }).to eq([ "pagos" ])
  end

  it "is not progress" do
    run(:AddLabel, story.id, text: "pagos")

    expect(Journal::Domain::Progress.standing(story.events.to_a)).to be_empty
  end

  it "shows three labels in a row, then how many more" do
    %w[uno dos tres cuatro cinco].each { |name| run(:AddLabel, story.id, text: name) }
    get project_path(cafe)

    expect(row_labels(story.id)).to eq(%w[cinco cuatro dos])
    expect(page.at_css("#story-#{story.id} .row-labels").text.squish).to end_with("+2")
  end

  it "puts the labels right after the title, on its line, and leaves no second line when nothing needs words" do
    run(:AddLabel, story.id, text: "pagos")
    get project_path(cafe)

    labels = page.at_css("#story-#{story.id} .row-labels")
    expect(labels.previous_element["class"]).to eq("row-title")
    expect(page.at_css("#story-#{story.id} .row-facts").element_children).to be_empty
  end

  it "opens the stories of a label in one more panel, only of its project" do
    run(:AddLabel, story.id, text: "necesita diseño")
    run(:AddLabel, add_story(other, "Pagar la renta").id, text: "necesita diseño")
    add_story(cafe, "Sin etiqueta")
    get project_path(cafe)

    submit(page.at_css("#story-#{story.id} .row-label-form"), { text: "etiqueta:\"necesita diseño\"", project_id: cafe.id })

    expect(request.fullpath).to eq(project_path(cafe, searching: 1))
    expect(page.at_css("#panel-search .panel-title").text).to eq("etiqueta:\"necesita diseño\"")
    expect(page.css("#panel-search .row-title").map { |title| title.text.sub(/\A#\d+/, "") }).to eq([ "Pagar con tarjeta guardada" ])
  end

  it "keeps only the stories that have every label searched, and the words too" do
    both = add_story(cafe, "Propina sugerida")
    run(:AddLabel, both.id, text: "pagos")
    run(:AddLabel, both.id, text: "necesita diseño")
    run(:AddLabel, story.id, text: "pagos")
    get project_path(cafe)

    submit(page.at_css("form.search"), { text: "etiqueta:pagos etiqueta:\"Necesita Diseño\"", project_id: cafe.id })
    expect(page.css("#panel-search .row-title").map { |title| title.text.sub(/\A#\d+/, "") }).to eq([ "Propina sugerida" ])

    submit(page.at_css("form.search"), { text: "etiqueta:pagos tarjeta", project_id: cafe.id })
    expect(page.css("#panel-search .row-title").map { |title| title.text.sub(/\A#\d+/, "") }).to eq([ "Pagar con tarjeta guardada" ])
  end

  it "lists the labels of the project by name in their panel, with their stories in the panels" do
    archived = add_story(cafe, "Vieja")
    run(:AddLabel, archived.id, text: "pagos")
    run(:Archive, archived.id)
    run(:AddLabel, story.id, text: "pagos")
    run(:AddLabel, story.id, text: "inicio")
    cafe.update!(open_panels: %w[labels])
    get project_path(cafe)

    expect(page.css("#panel-labels .label-line").map { |line| line.text.squish }).to eq([ "inicio 1", "pagos 1" ])
  end

  it "keeps the labels of an archived story, and offers no change to them" do
    run(:AddLabel, story.id, text: "pagos")
    run(:Archive, story.id)
    get story_path(story)

    expect(chips).to eq([ "pagos" ])
    expect(page.at_css("#label-add-#{story.id}")).to be_nil
    expect(page.at_css(".chip form")).to be_nil
  end
end
