require "rails_helper"

RSpec.describe "Spaces", type: :request do
  let!(:cafe) { create_project(name: "Cafetería Nube", space: "Freelance") }

  before do
    create_owner
    log_in
  end

  def rows = page.css(".space-row").map { |row| row.css(".space-name, .secondary").map(&:text) }

  it "are created in the settings, which My work leads to, and wait for a first project" do
    get root_path
    expect(page.css(".sidebar-space").to_h { |link| [ link.text, link["href"] ] }).to include("Freelance", "+ Nuevo espacio" => settings_path(anchor: "new-space"))

    get settings_path
    submit(page.at_css(".space-new"), { name: "  Empleo " })

    expect(notice).to include("ya existe el espacio Empleo")
    expect(rows).to eq([ [ "Freelance", "1 proyecto" ], [ "Empleo", "sin proyectos" ] ])
    expect(page.css(".sidebar-space").map(&:text)).to include("Empleo")
    get page.at_css("a[aria-label='Agregar proyecto en Empleo']")["href"]
    expect(page.at_css("select option[selected]").text).to eq("Empleo")
  end

  it "offer to create their first project, and ask for nothing of a project until there is one" do
    empty = Space.create!(name: "Empleo")
    get root_path(space_id: empty.id)
    expect(page.at_css("main").text).to include("Este espacio todavía no tiene proyectos.", "Nada listo para empezar.")
    expect(page.at_css("main").text).not_to include("Abre un proyecto")

    get page.at_css("main .panel-empty a")["href"]
    expect(page.at_css("select option[selected]").text).to eq("Empleo")
  end

  it "say that they have no active projects when theirs are paused, and offer no first one" do
    cafe.pauses.create!(paused_on: Date.current)
    get root_path(space_id: cafe.space_id)

    expect(page.at_css("main").text).to include("Aquí no hay proyectos activos.")
    expect(page.css("main .panel-empty a")).to be_empty
  end

  it "change their name and keep their projects" do
    get settings_path
    submit(page.at_css(".space-rename form"), { _method: "patch", name: "Clientes" })

    expect(notice).to include("ahora se llama Clientes")
    expect(cafe.reload.space.name).to eq("Clientes")
  end

  it "say why a name is refused, and keep what was written" do
    Space.create!(name: "Empleo")
    get settings_path
    submit(page.at_css(".space-new"), { name: "FREELANCE" })
    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at_css(".space-new [role=alert]").text).to be_present
    expect(page.at_css("#new-space")["value"]).to eq("FREELANCE")
    expect(page.at_css(".account [aria-current]").text.squish).to eq("Ajustes de la cuenta")

    submit(page.at_css(".space-rename form"), { _method: "patch", name: "Empleo" })
    expect(page.at_css(".space-rename[open] input[type=text]")["value"]).to eq("Empleo")
    expect(rows.first).to eq([ "Freelance", "1 proyecto" ])
    expect(Space.pluck(:name)).to contain_exactly("Freelance", "Empleo")
  end
end
