require "rails_helper"

RSpec.describe "Moving a story to another project", type: :request do
  let(:cafe) { create_project(starting_velocity: 8) }
  let(:shop) { create_project(name: "Tienda en línea") }
  let(:job) { create_project(name: "Mis pendientes", space: "Empleo") }
  let!(:story) { take(add_story(cafe, "Pagar con tarjeta guardada"), "start") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
    add_story(shop, "Catálogo", panel: "icebox", points: nil)
    job
  end

  def press(form, **changed)
    submit(form, form.css("input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }.merge(changed))
  end

  def move_to(project, from: page_of(story))
    get from
    press(page.css("form[action='#{project_story_path(story)}']").find { |form| form.at_css("input[name=project_id]")["value"] == project.id.to_s })
  end

  def search(text, from:)
    get from
    submit(page.at_css("form.search"), page.css("form.search input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }.merge("text" => text))
  end

  def found = page.css(".row-found .row-title").map { |link| link.text.sub(/\A#\d+/, "") }
  def history = page.css(".history li > span").map { |line| line.text.squish }

  it "offers only the other projects of its space" do
    get page_of(story)

    expect(page.css("details.menu button").map(&:text)).to include("Pasar a Tienda en línea")
    expect(page.text).not_to include("Pasar a Mis pendientes")
    expect(page.text).not_to include("Pasar a Cafetería Nube")
  end

  it "takes the next number of the new project, arrives Unstarted at the top of its Icebox, and says where it went" do
    old = story.number
    move_to(shop)

    expect(story.reload).to have_attributes(project: shop, number: 2, list: "icebox", state: "unstarted")
    expect(titles(shop, "icebox")).to eq([ "Pagar con tarjeta guardada", "Catálogo" ])
    expect(notice).to start_with("#2 pasó a Tienda en línea, arriba del Icebox. Antes era Cafetería Nube ##{old}.")
    get page_of(story)
    expect(history.first).to eq("Pasa a Tienda en línea, al Icebox. Antes era Cafetería Nube ##{old}")
  end

  it "keeps its old number leading to it, from the search of its old project and of its space" do
    old = story.number
    add_story(cafe, "Otra")
    move_to(shop)

    search("##{old}", from: project_path(cafe))
    expect(found).to eq([ story.title ])
    expect(page.css(".row-found .row-project").map(&:text)).to eq([ "Tienda en línea" ])
    search("##{old}", from: root_path(space_id: cafe.space_id))
    expect(found).to contain_exactly(story.title, "Catálogo")
    search("#2 tarjeta", from: project_path(cafe))
    expect(found).to be_empty
  end

  it "takes its labels by name, and leaves behind those that no other story has" do
    kept = add_story(cafe, "Propina")
    run(:AddLabel, story.id, text: "pagos")
    run(:AddLabel, story.id, text: "tarjetas")
    run(:AddLabel, kept.id, text: "pagos")
    run(:AddLabel, add_story(shop, "Carrito").id, text: "pagos")
    move_to(shop)

    expect(story.reload.labels.map { |label| [ label.project, label.name ] }).to eq([ [ shop, "pagos" ], [ shop, "tarjetas" ] ])
    expect(cafe.labels.map(&:name)).to eq([ "pagos" ])
    expect(shop.labels.map(&:name)).to eq(%w[pagos tarjetas])
  end

  it "goes back on undo with its number, its place, its state and its labels, and leaves an alias only for the number it took" do
    old = story.number
    run(:AddLabel, story.id, text: "pagos")
    move_to(shop)
    taken = story.reload.number
    press(page.at_css(".notice-undo").ancestors("form").first)

    expect(story.reload).to have_attributes(project: cafe, number: old, list: "current", state: "started")
    expect(story.labels.map { |label| [ label.project, label.name ] }).to eq([ [ cafe, "pagos" ] ])
    expect(StoryAlias.pluck(:project_id, :number, :story_id)).to eq([ [ shop.id, taken, story.id ] ])
    expect(shop.labels).to be_empty
    expect(shop.reload.next_number).to eq(3)
  end

  it "takes back on undo the number of the last trip, after going and coming more than once" do
    first = story.number
    run(:ChangeProject, story.id, project_id: shop.id)
    run(:ChangeProject, story.id, project_id: cafe.id)
    second = story.reload.number
    run(:ChangeProject, story.id, project_id: shop.id)
    run(:Undo, story.events.last.id)

    expect(story.reload).to have_attributes(project: cafe, number: second)
    expect(StoryAlias.where(project: cafe).pluck(:number)).to eq([ first ])
  end

  it "leaves the old project's strip once the story works in another one" do
    run(:WriteNote, story.id, body: "Probada con tarjeta vencida")
    run(:ChangeProject, story.id, project_id: shop.id)
    run(:Start, story.id)
    get project_path(cafe)

    expect(page.at_css(".left-off")).to be_nil
  end

  it "refuses a project of another space, whatever the form says, and changes nothing" do
    get page_of(story)
    press(page.at_css("form[action='#{project_story_path(story)}']"), "project_id" => job.id.to_s)

    expect(notice).to include("Ese proyecto es de otro espacio, y una historia nunca cambia de espacio.")
    expect(story.reload.project).to eq(cafe)
    expect(StoryAlias.count).to eq(0)
  end

  it "moves nothing accepted or archived, and offers nothing either" do
    accepted = take(add_story(cafe, "Hecha"), "start", "finish", "deliver", "accept")
    archived = add_story(cafe, "Vieja").tap { |old| run(:Archive, old.id) }
    get page_of(accepted)

    expect(page.text).not_to include("Pasar a Tienda en línea")
    expect(run(:ChangeProject, accepted.id, project_id: shop.id)).to refused(:accepted_stays)
    expect(run(:ChangeProject, archived.id, project_id: shop.id)).to refused(:archived)
  end
end
