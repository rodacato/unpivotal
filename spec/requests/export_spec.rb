require "rails_helper"

RSpec.describe "Exporting", type: :request do
  let(:cafe) { create_project(name: "Cafetería Nube", space: "Freelance") }
  let(:tasks) { create_project(name: "Mis pendientes", space: "Empleo") }

  before do
    create_owner
    log_in
  end

  def export(*spaces)
    post export_path, params: { space_ids: spaces.map(&:id) }
    JSON.parse(files.fetch("export.json"))
  end

  # The files in the .tar that was downloaded, by their names.
  def files
    tar = Gem::Package::TarReader.new(StringIO.new(response.body.b))
    tar.each.to_h { |entry| [ entry.full_name, entry.read.to_s.b ] }
  end

  # Every row of a kind in the file, wherever it is nested.
  def rows(file, kind)
    spaces = file["spaces"]
    projects = spaces.flat_map { |space| space["projects"] }
    stories = projects.flat_map { |project| project["stories"] }
    { "spaces" => spaces, "projects" => projects, "project_pauses" => projects.flat_map { |project| project["pauses"] },
      "project_repositories" => projects.flat_map { |project| project["repositories"] },
      "project_logos" => projects.flat_map { |project| project["logos"] },
      "labels" => projects.flat_map { |project| project["labels"] }, "epics" => projects.flat_map { |project| project["epics"] },
      "stories" => stories, "weeks_off" => file["weeks_off"] }
      .fetch(kind) { stories.flat_map { |story| story.fetch(kind) } }
  end

  # The row of an image or a logo names its file in the .tar; its bytes are read from there, as the database gives them to JSON.
  def bytes_beside(row)
    row["file"] ? row.merge("data" => files.fetch(row["file"]).as_json) : row
  end

  it "holds every row of every table, also what was archived or has ended" do
    story = take(add_story(cafe, description: "El texto del owner"), "start")
    run(:EditText, story.id, field: "description", text: "Resumen", was: "El texto del owner", actor: Actor.agent("claude"))
    run(:WriteNote, story.id, body: "Falta el caso de un producto agotado.")
    run(:AddTasks, story.id, text: "[x] Copiar el pedido\nAvisar si se agotó")
    run(:RemoveTask, story.tasks.first.id)
    run(:AddLabel, story.id, text: "pagos")
    run(:ChangeEpic, story.id, epic_id: cafe.epics.create!(name: "Pagos", position: 1).id)
    run(:AddImage, story.id, filename: "boceto.png", data: TestImages::PNG)
    blocker = run(:Block, story.id, reason: "Espera los precios").value!.data["blocker_id"]
    run(:Unblock, blocker)
    run(:Archive, add_story(cafe, "Vieja").id)
    cafe.repositories.create!(address: "github.com/nube/cafeteria")
    cafe.put_logo(TestImages::WEBP)
    cafe.pauses.create!(paused_on: Date.new(2026, 12, 8), resumed_on: Date.new(2026, 12, 9))
    WeekOff.create!(starts_on: Date.new(2026, 12, 21))

    file = export(cafe.space)
    tables = ActiveRecord::Base.connection.tables - %w[ar_internal_metadata schema_migrations owners identities sessions agents agent_tokens]

    tables.each do |table|
      model = { "weeks_off" => WeekOff }.fetch(table) { table.classify.constantize }
      saved = model.order(:id).map { |row| row.attributes.as_json }
      exported = rows(file, table).map { |row| bytes_beside(row).slice(*saved.first.keys) }.sort_by { |row| row["id"] }
      expect(exported).to eq(saved), "#{table} is not whole in the export"
    end
  end

  it "includes only the spaces that were named" do
    add_story(cafe)
    add_story(tasks, "Revisar el contrato del API")

    expect(export(cafe.space)["spaces"].pluck("name")).to eq([ "Freelance" ])
    expect(response.body).not_to include("Empleo", "Mis pendientes", "Revisar el contrato del API")
    expect(export(cafe.space, tasks.space)["spaces"].pluck("name")).to eq(%w[Freelance Empleo])
  end

  it "names no space by itself, and asks for one" do
    tasks
    get settings_path
    expect(page.css("input[type=checkbox]").map { |box| [ box.parent.text.squish, box["checked"] ] }).to eq([ [ "Empleo", nil ] ])

    post export_path
    expect(response).to redirect_to(settings_path)
    follow_redirect!
    expect(notice).to include("Elige al menos un espacio.")
  end

  it "is reached from My work and from the settings of a project" do
    get root_path
    expect(page.at_css(".account a")["href"]).to eq(settings_path)
    get edit_project_path(cafe)
    expect(page.at_css("a:contains('Ir a exportar')")["href"]).to eq(settings_path(anchor: "export"))
  end

  it "is a file with its date that no cache keeps" do
    travel_to BoardHelper::THURSDAY
    log_in
    export(cafe.space)

    expect(response.headers["content-disposition"]).to include("attachment", "unpivotal-2026-12-10.tar")
    expect(response.headers["cache-control"]).to eq("no-store")
  end

  it "holds nothing about the owner's login" do
    cafe
    export(cafe.space)

    expect(response.body).not_to include("password", Owner.first.password_digest)
  end

  it "answers to no link, so another page cannot make the browser save it" do
    get "#{export_path}?space_ids[]=#{cafe.space_id}"

    expect(response).to have_http_status(:not_found)
  end

  it "needs a login" do
    delete session_path
    post export_path, params: { space_ids: [ cafe.space_id ] }

    expect(response).not_to have_http_status(:ok)
    expect(response.body).not_to include("Cafetería Nube")
  end
end
