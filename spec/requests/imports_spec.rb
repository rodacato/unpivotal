require "rails_helper"

RSpec.describe "Importing a board", type: :request do
  let(:board) do
    github_board(
      github_item("Modo oscuro", kind: "Feature"), github_item("Se cae al pagar", status: "In progress", kind: "Bug"),
      github_item("Pagar con tarjeta", status: "Ready", kind: "Feature"), github_item("Menú del día", status: "Done")
    )
  end
  let(:folder) { Rails.root.join("tmp/imports") }
  let(:project) { { name: "Cafetería Nube", space: "Freelance", starting_velocity: 8 } }

  before do
    create_owner
    log_in
  end

  after { files.each { |file| FileUtils.rm_f(file) } }

  def files = Dir.glob("#{folder}/*.json")
  def main = page.at_css("main").text.squish

  def choose(text)
    post imports_path, params: { file: Rack::Test::UploadedFile.new(StringIO.new(text), "application/json", original_filename: "tablero.json") }
    follow_redirect! if response.redirect?
  end

  def import(**changes)
    patch page.at_css("#import-form")["action"], params: project.merge(changes)
    follow_redirect! if response.redirect?
  end

  it "shows what would enter, and then brings exactly that" do
    get new_import_path
    choose(board)
    expect(main).to include("Current 1 en curso", "Backlog 0", "Icebox 2 1 estaba lista o en curso y espera sus puntos hasta arriba.", "Importar 3 historias")
    expect(main).to match(/No entra 1 ya hecha\b/)
    expect(Project.count).to eq(0)

    import
    expect(notice).to include("entraron 3 historias")
    expect(panel_text("Current")).to include("Se cae al pagar Finish")
    expect(titles(Project.last, "icebox")).to eq([ "Pagar con tarjeta", "Modo oscuro" ])
    expect(files).to be_empty
  end

  it "keeps the preview and what was written when the project is wrong" do
    create_project
    choose(board)
    import(name: "Cafetería Nube")

    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at_css("[role=alert]").text).to include("El nombre ya existe")
    expect(page.at_css("#space, [name=space]")["value"]).to eq("Freelance")
    expect(Project.count).to eq(1)

    import(name: "Otra")
    expect(Project.last.stories.count).to eq(3)
  end

  it "explains a file that does not work" do
    choose("hola")
    expect(main).to include("Ese archivo no es JSON")
    choose(github_board(github_item("Uno"), total: 104))
    expect(main).to include("El archivo trae 1 de 104. Vuelve a sacarlo con --limit 104.")
    post imports_path
    expect(main).to include("Elige el archivo del tablero.")
    expect(files).to be_empty
  end

  it "forgets the file when the owner cancels, and says so later" do
    choose(board)
    address = request.path
    press("Cancelar")
    expect(files).to be_empty

    get address
    follow_redirect!
    expect(notice).to include("El archivo ya no está")
  end

  it "writes the titles of the file as text" do
    choose(github_board(github_item("<script>alert(1)</script>")))

    expect(page.at_css(".import-items li").text).to eq("<script>alert(1)</script>")
  end

  it "asks for a login" do
    delete session_path
    post imports_path, params: { file: "x" }

    expect(response).to redirect_to(new_session_path)
  end

  it "keeps in Current the order of the preview" do
    items = %w[P1 P2 P3].flat_map { |priority| [ "In progress", "In review", "Delivered" ].map { |status| github_item("#{status} #{priority}", status:, priority:, kind: "Bug") } }
    choose(github_board(*items))
    shown = page.css(".import-plan .fact").first.css("li").map { |item| item.text.squish }
    import

    expect(titles(Project.last, "current")).to eq([ "Delivered", "In review", "In progress" ].flat_map { |status| %w[P1 P2 P3].map { |priority| "#{status} #{priority}" } })
    expect(shown).to eq(titles(Project.last, "current"))
  end
end
