require "rails_helper"

# What narrows the menu runs in the browser. These examples hold what it narrows and what the server finds.
RSpec.describe "Finding a place from the project menu", type: :request do
  let(:cafe) { create_project }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def places(heading)
    group = page.css("#switcher section").find { |section| section.at_css("h2").text == heading }
    group.css("a").to_h { |link| [ link.at_css(".switcher-item-name").text, link["href"] ] }
  end

  def find_stories(text, here: nil) = post(finder_path, params: { text:, here: })
  def found = page.css("#finder-stories a").map { |link| link.at_css(".switcher-item-name").text.squish }

  it "leads to every page, and to the settings of the project in view" do
    get project_path(cafe)

    expect(places("Páginas")).to eq(
      "Ajustes del proyecto" => edit_project_path(cafe), "Mi trabajo" => root_path, "Lado a lado" => side_by_side_path,
      "Resumen" => summary_path, "Cycle y Review" => cycle_path, "Ajustes de la cuenta" => settings_path
    )
    expect(places("Acciones").keys).to eq([ "Nueva historia", "Nuevo proyecto en Freelance", "Importar" ])
  end

  it "offers nothing of a project where none is in view" do
    cafe
    get root_path

    expect(places("Páginas").keys).not_to include("Ajustes del proyecto")
    expect(places("Acciones").keys).to eq([ "Nuevo proyecto", "Importar" ])
  end

  describe "the spaces" do
    let!(:garden) { create_project(name: "Huerto", space: "Personal") }

    def open_spaces = page.css("#switcher section:not([hidden]) h2").map(&:text)
    def folded_spaces = page.css("#switcher details:not([open]) summary").map { |line| line.text.squish }
    def new_project_links = page.css("#switcher a[href^='#{new_project_path}']").to_h { |link| [ link.text.squish, link["href"] ] }

    before { take(add_story(cafe), "start") }

    it "opens that of the project in view, and folds each other one with what it has in progress" do
      get project_path(garden)

      expect(open_spaces).to eq([ "Personal" ])
      expect(folded_spaces).to eq([ "Freelance 1 en curso" ])
      expect(new_project_links).to eq("Nuevo proyecto en Personal" => new_project_path(space_id: garden.space_id))
    end

    it "opens the one chosen in My work" do
      get root_path(space_id: cafe.space_id)

      expect(open_spaces).to eq([ "Freelance" ])
      expect(folded_spaces).to eq([ "Personal nada en curso" ])
      expect(new_project_links).to eq("Nuevo proyecto en Freelance" => new_project_path(space_id: cafe.space_id))
    end

    it "opens all of them where none is in view" do
      get root_path

      expect(open_spaces).to eq(%w[Personal Freelance])
      expect(folded_spaces).to be_empty
      expect(new_project_links).to eq("Nuevo proyecto" => new_project_path)
    end

    it "opens all of them where the one chosen has no projects yet, and offers to make its first" do
      learning = Space.create!(name: "Aprendizaje")
      get root_path(space_id: learning.id)

      expect(open_spaces).to eq(%w[Personal Freelance])
      expect(folded_spaces).to be_empty
      expect(new_project_links).to eq("Nuevo proyecto en Aprendizaje" => new_project_path(space_id: learning.id))
    end

    it "leaves a paused project out of the total, as its own line does" do
      cafe.pauses.create!(paused_on: Date.current)
      get project_path(garden)

      expect(folded_spaces).to eq([ "Freelance nada en curso" ])
    end
  end

  it "knows each place by its name in both languages" do
    get project_path(cafe)

    words = page.css("#switcher [data-only-found]").map { |link| link["data-words"] }
    expect(words).to include(a_string_including("Ajustes de la cuenta", "Account settings"), a_string_including("Nueva historia", "New story"))
  end

  it "holds only links, so no choice changes a story" do
    get project_path(cafe)

    expect(page.css("#switcher form").map { |form| form["action"] }).to eq([ finder_path ])
    expect(page.css("#switcher [data-finder-target=item]").map(&:name).uniq).to eq([ "a" ])
  end

  it "finds the stories of every project, those of the project in view first, and says whose they are" do
    away = add_story(create_project(name: "Huerto", space: "Personal"), "Pagar las semillas")
    near = add_story(cafe, "Pagar con tarjeta")

    find_stories("pagar", here: cafe.id)
    expect(found).to eq([ "##{near.number} Pagar con tarjeta", "##{away.number} Pagar las semillas" ])
    expect(page.css("#finder-stories .switcher-status").map(&:text)).to eq([ "Cafetería Nube", "Huerto" ])
    expect(page.at_css("#finder-stories a")["href"]).to eq(page_of(near))
  end

  it "finds those of the project in view even when the others fill the limit of a search" do
    stub_const("Search::MOST", 2)
    away = create_project(name: "Huerto", space: "Personal")
    2.times { |time| add_story(away, "Pagar las semillas #{time}") }
    near = add_story(cafe, "Pagar con tarjeta", panel: "icebox")

    find_stories("pagar", here: cafe.id)
    expect(found.first).to eq("##{near.number} Pagar con tarjeta")
  end

  it "puts the story with the number written before those that only mention it" do
    first = add_story(cafe, "Abrir la caja")
    9.times { |time| add_story(cafe, "Mesa #{first.number} turno #{time}") }

    find_stories("##{first.number}")
    expect(found.first).to eq("##{first.number} Abrir la caja")
  end

  it "shows a few and leads to all of them, searched in every project" do
    (QuickSearch::MOST + 1).times { |time| add_story(cafe, "Mesa #{time}") }

    find_stories("mesa", here: cafe.id)
    expect(found.size).to eq(QuickSearch::MOST)
    all = page.at_css("#finder-stories button")
    expect(all["formaction"]).to eq(search_path)

    post all["formaction"], params: { text: "mesa", here: cafe.id }
    follow_redirect!
    expect(page.css(".row-found").size).to eq(QuickSearch::MOST + 1)
  end

  it "leaves out archived stories and those of an archived project" do
    archived = create_project(name: "Huerto")
    add_story(archived, "Pagar las semillas")
    post project_archive_path(archived)
    run(:Archive, add_story(cafe, "Pagar con vales").id)

    find_stories("pagar")
    expect(found).to be_empty
  end

  it "keeps the last search of the owner as it was" do
    add_story(cafe, "Pagar con tarjeta")
    post search_path, params: { text: "tarjeta" }
    find_stories("otra cosa")

    get search_path
    expect(page.at_css("h1").text).to eq("tarjeta")
  end

  it "answers nothing without a session" do
    add_story(cafe, "Pagar con tarjeta")
    delete session_path
    find_stories("pagar")

    expect(response).to redirect_to(new_session_path)
  end
end
