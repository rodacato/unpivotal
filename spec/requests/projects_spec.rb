require "rails_helper"

RSpec.describe "Spaces and projects", type: :request do
  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def fill_project(**fields)
    get new_project_path
    submit(page.at_css("main form"), { project: { name: "Huerto", new_space: "", starting_velocity: 5 }.merge(fields) })
  end

  it "creates the first project together with its space, and opens it empty" do
    fill_project(new_space: "Personal")

    expect(Project.last).to have_attributes(name: "Huerto", began_on: Date.new(2026, 12, 10), space: have_attributes(name: "Personal"))
    expect(page.at_css("h1").text).to eq("Huerto")
    expect(panel_text("Current")).to include("Iteración 1", "7–13 dic", "0 por terminar · caben 5 más", "Aquí va lo que decidiste hacer esta semana")
    expect(panel_text("Icebox")).to include("Empieza aquí.", "Agregar historia")
    expect(page.at_css(".strip").text).to include("La velocidad es la inicial hasta cerrar la primera iteración que cuente.")
  end

  it "says under the starting velocity what that number is" do
    get new_project_path

    field = page.at_css("input#project_starting_velocity")
    expect(page.at_css("##{field['aria-describedby']}").text)
      .to eq("Cuántos puntos crees aceptar por semana. La velocidad la usa hasta cerrar la primera iteración que cuente.")
  end

  it "uses the space that already has that name" do
    fill_project(new_space: "Personal")
    fill_project(name: "Recetario", new_space: "personal")
    fill_project(name: "Diario", space_id: Space.last.id)

    expect(Space.count).to eq(1)
    expect(Space.last.projects.count).to eq(3)
  end

  it "says what is missing and keeps what was written" do
    fill_project(starting_velocity: 0)

    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at_css("[role=alert]").text).to include("El espacio hace falta.", "La velocidad inicial debe estar entre 1 y 100.")
    expect(page.at_css("#project_name")["value"]).to eq("Huerto")
  end

  it "refuses a second project with the same name in a space" do
    2.times { fill_project(new_space: "Personal") }

    expect(page.at_css("[role=alert]").text).to include("El nombre ya existe.")
  end

  it "lists every project by space, and the switcher marks the open one" do
    huerto = create_project(name: "Huerto", space: "Personal")
    nube = create_project(name: "Cafetería Nube", space: "Freelance")
    take(add_story(nube), "start")

    get project_path(nube)
    switcher = page.at_css("#switcher")
    expect(switcher.css("section:not([hidden]) h2, details h2").map(&:text)).to eq(%w[Personal Freelance])
    expect(switcher.at_css("[aria-current]").text.squish).to eq("Cafetería Nube 1 en curso")
    expect(switcher.at_css("a[href='#{project_path(huerto)}']").text.squish).to eq("Huerto sin historias")
  end

  # The question itself is asked by application.js, which no spec runs.
  it "marks its settings so that leaving them with changes asks first, but for Cancelar, and also after they are refused" do
    project = create_project
    get edit_project_path(project)
    form = page.at_css("form.stacked-form")
    expect(form.key?("data-asks-first")).to be(true)
    expect(form.key?("data-refused")).to be(false)
    expect(form.css("a[data-discards]").map(&:text)).to eq([ "Cancelar" ])

    submit(form, { _method: "patch", project: { name: "" } })
    expect(page.at_css("form.stacked-form").key?("data-refused")).to be(true)
  end

  it "remembers the panels that each project has open" do
    nube = create_project
    huerto = create_project(name: "Huerto")
    get project_path(nube)
    press("Cerrar Icebox")

    expect(panel("Icebox")).to be_nil
    get project_path(nube)
    expect(panel("Icebox")).to be_nil
    expect(page.at_css("button[aria-label='Panel Icebox']")["aria-pressed"]).to eq("false")
    get project_path(huerto)
    expect(panel("Icebox")).to be_present

    get project_path(nube)
    press("Panel Icebox")
    expect(panel("Icebox")).to be_present
  end

  it "closes a panel that was adding a story" do
    get project_path(create_project, adding: "icebox")
    press("Cerrar Icebox")

    expect(panel("Icebox")).to be_nil
  end

  it "goes to the board when a panel is chosen from a story" do
    project = create_project(open_panels: %w[current backlog])
    get page_of(add_story(project))
    press("Panel Icebox")

    expect(request.path).to eq(project_path(project))
    expect(panel("Icebox")).to be_present
  end

  describe "a panel opened beside three" do
    let(:project) { create_project(open_panels: %w[current backlog icebox]) }

    def in_view = page.css(".board > section.panel:not([data-narrow-only])").map { it["aria-label"] }

    def marked = page.css("nav.sidebar-toggles button[aria-pressed=true]").map { it.text.squish }
    def revealed = page.css(".board > section.panel[data-controller~=reveal]").map { it["aria-label"] }

    it "changes no other, when it opens or when another closes, and the sidebar marks what is in view" do
      get project_path(project)
      press("Panel Epics", inside: page.at_css(".sidebar"))
      expect(in_view).to eq(%w[Current Backlog Icebox Epics])
      expect(marked).to eq(in_view)
      expect(revealed).to eq([ "Epics" ])

      press("Panel Backlog", inside: page.at_css(".sidebar"))
      expect(in_view).to eq(%w[Current Icebox Epics])
      expect(marked).to eq(in_view)
    end

    it "stays in view while a story is opened in another panel" do
      story = add_story(project, "Cobrar en efectivo", panel: "current")
      get project_path(project)
      press("Panel Epics", inside: page.at_css(".sidebar"))
      get row(story).at_css("a.row-title")["href"]

      expect(in_view).to eq(%w[Current Backlog Icebox Epics])
    end

    it "is in view when chosen from a story" do
      get page_of(add_story(project))
      press("Panel Epics")

      expect(in_view).to eq(%w[Current Backlog Icebox Epics])
    end
  end

  it "lists what was archived in its settings, and brings it back from there" do
    project = create_project
    story = add_story(project, "Programa de puntos")
    run(:Archive, story.id)
    get edit_project_path(project)
    press("Restaurar ##{story.number}")

    expect(request.path).to eq(edit_project_path(project))
    expect(page.css(".archived li")).to be_empty
    expect(titles(project, "backlog")).to eq([ "Programa de puntos" ])
  end

  it "folds the sidebar and remembers it in every project" do
    get project_path(create_project)
    press("Plegar la barra lateral")
    get project_path(create_project(name: "Huerto"))

    expect(page.at_css(".sidebar")["data-folded"]).not_to be_nil
    press("Abrir la barra lateral")
    expect(page.at_css(".sidebar")["data-folded"]).to be_nil
  end

  it "shows no dates while the project is paused" do
    project = create_project
    add_story(project)
    get edit_project_path(project)
    press("Pausar proyecto")

    expect(page.at_css(".strip").text).to include("En pausa")
    expect(panel_text("Backlog")).to include("Pagar con tarjeta guardada")
    expect(panel_text("Backlog")).not_to include("Iteración", "Velocidad")

    get edit_project_path(project)
    press("Reanudar proyecto")
    expect(panel_text("Backlog")).to include("Velocidad 5")
  end

  it "changes its name and starting velocity" do
    project = create_project
    get edit_project_path(project)
    submit(page.at_css("main form"), { _method: "patch", project: { name: "Nube", starting_velocity: 9 } })

    expect(page.at_css("h1").text).to eq("Nube")
    expect(panel_text("Backlog")).to include("Velocidad 9")
  end

  it "starts in Spanish for the agents, and their language is chosen in its settings" do
    fill_project(new_space: "Casa")
    project = Project.find_by!(name: "Huerto")
    get edit_project_path(project)
    expect(page.at_css("select[name='project[language]'] option[selected]").text).to eq("Español")

    submit(page.at_css("main form"), { _method: "patch", project: { name: "Huerto", starting_velocity: 5, language: "en" } })
    get edit_project_path(project)
    expect(page.at_css("select[name='project[language]'] option[selected]").text).to eq("Inglés")
  end

  it "is not confidential until its settings say so, and can stop being it" do
    project = create_project
    get edit_project_path(project)
    expect(page.at_css("input[type=checkbox][name='project[confidential]']")["checked"]).to be_nil

    [ "1", "0" ].each do |marked|
      submit(page.at_css("main form"), { _method: "patch", project: { confidential: marked } })
      get edit_project_path(project)
      expect(page.at_css("input[type=checkbox][name='project[confidential]']")["checked"].present?).to be(marked == "1")
    end
  end

  it "leaves no new space behind when the project is refused" do
    get new_project_path
    [ { name: "  " }, { name: "Huerto", starting_velocity: 0 } ].each do |wrong|
      expect { post projects_path, params: { project: { starting_velocity: 5, new_space: "Casa", **wrong } } }.not_to change(Space, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  it "refuses a language that it does not offer" do
    project = create_project
    patch project_path(project), params: { project: { name: project.name, starting_velocity: 5, language: "fr" } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(project.reload.language).to eq("es")
  end

  describe "the repositories" do
    def save_repositories(project, *written)
      get edit_project_path(project)
      send_repositories(page.at_css("main form"), *written)
    end

    def send_repositories(form, *written)
      shown = form.at_css("[name='project[repositories_shown]']")["value"]
      submit(form, { _method: "patch", project: { repository_lines: written.join("\r\n"), repositories_shown: shown } })
    end

    def addresses_of(project) = project.repositories.reload.map(&:address)

    it "is the same one however its address is written" do
      project = create_project
      [ "https://github.com/Nube/cafeteria.git", "git@github.com:nube/cafeteria.git", "ssh://git@github.com:22/nube/cafeteria",
        "https://persona@github.com/nube/cafeteria/", " github.com/nube/cafeteria " ].each do |address|
        save_repositories(project)
        save_repositories(project, address)

        expect(addresses_of(project)).to eq([ "github.com/nube/cafeteria" ])
      end
    end

    it "gives the same address when it is written again" do
      [ "git@github.com:nube/tienda.git.git", "https://github.com/nube/tienda.git/", ".git.git", "ssh://git@gitlab.com:22/grupo/tienda" ].each do |written|
        once = Repository.address(written)
        expect(once && Repository.address(once)).to eq(once)
      end
      expect(Repository.address(".git.git")).to be_nil
    end

    it "keeps an owner that is a number, which is not a port" do
      { "git@github.com:12345/tienda.git" => "github.com/12345/tienda", "https://gitlab.com:8443/123/grupo/tienda" => "gitlab.com/123/grupo/tienda",
        "git@gitlab.com:123/grupo/tienda.git" => "gitlab.com/123/grupo/tienda" }.each do |written, address|
        expect(Repository.address(written)).to eq(address)
      end
    end

    it "are written one for each line, and a line that goes takes its repository away" do
      project = create_project
      save_repositories(project, "https://github.com/nube/web.git", "", "git@github.com:nube/api.git", "github.com/nube/web")
      expect(addresses_of(project)).to eq(%w[github.com/nube/web github.com/nube/api])

      get edit_project_path(project)
      expect(page.at_css("textarea").text.strip).to eq("github.com/nube/web\ngithub.com/nube/api")
      save_repositories(project, "github.com/nube/api", "github.com/nube/movil")
      expect(addresses_of(project)).to eq(%w[github.com/nube/api github.com/nube/movil])
      save_repositories(project, " ")
      expect(addresses_of(project)).to be_empty
    end

    it "keep the one that an agent added after the page was opened, also when a save is refused first" do
      project = create_project(repositories: %w[github.com/nube/web github.com/nube/viejo])
      get edit_project_path(project)
      opened = page.at_css("main form")
      project.repositories.create!(address: "github.com/nube/api")

      send_repositories(opened, "github.com/nube/web", "cafetería")
      send_repositories(page.at_css("main form"), "github.com/nube/web")
      expect(addresses_of(project)).to eq(%w[github.com/nube/web github.com/nube/api])
    end

    it "say which line is wrong or belongs to another project, save nothing and keep what was written" do
      create_project(name: "Huerto", repositories: [ "github.com/nube/huerto" ])
      project = create_project(repositories: [ "github.com/nube/web" ])

      save_repositories(project, "github.com/nube/api", "cafetería", "https://github.com/nube/huerto")
      expect(page.at_css("[role=alert]").text).to include("El repositorio cafetería no es una dirección válida.", "El repositorio github.com/nube/huerto ya es de otro proyecto.")
      expect(page.at_css("textarea").text).to include("cafetería", "https://github.com/nube/huerto")
      expect(addresses_of(project)).to eq([ "github.com/nube/web" ])
    end
  end
end
