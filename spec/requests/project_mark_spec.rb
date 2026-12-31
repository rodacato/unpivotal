require "rails_helper"

RSpec.describe "The mark of a project", type: :request do
  let(:cafe) { create_project(name: "Cafetería Nube") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  around do |example|
    Dir.mktmpdir { |folder| @folder = folder and example.run }
  end

  def upload(name, bytes, type = "image/png")
    path = File.join(@folder, name)
    File.binwrite(path, bytes)
    Rack::Test::UploadedFile.new(path, type, true, original_filename: name)
  end

  # Everything of the settings is one form, saved with one button.
  def save(**fields)
    get edit_project_path(cafe)
    submit(page.at_css("form.stacked-form"), { _method: "patch", project: { name: "Cafetería Nube", **fields } })
  end

  def problem = page.at_css("[role=alert]")&.text.to_s

  let(:logo) { TestImages.png(128) }

  def switcher_mark = page_with_marks.at_css(".switcher-button .project-mark")
  def favicon = page.at_css("link[rel=icon]")["href"]

  it "is the initials of its name on a color until the owner chooses, beside the name in the bar and in the menu" do
    get project_path(cafe)

    expect(switcher_mark.text).to eq("CN")
    expect(page_with_marks.at_css("#switcher .switcher-item[aria-current] .project-mark").text).to eq("CN")
    expect(switcher_mark.at_css("rect")["fill"]).to eq(ProjectMark::COLORS[cafe.color])
  end

  it "takes the letters and the color that the owner writes" do
    save(mark_letters: "nub", mark_color: "magenta")

    expect(switcher_mark.text).to eq("NUB")
    expect(switcher_mark.at_css("rect")["fill"]).to eq(ProjectMark::COLORS["magenta"])
    get edit_project_path(cafe)
    expect(page.at_css("input[name='project[mark_color]'][checked]")["value"]).to eq("magenta")
  end

  it "goes back to the letters of the name when the field is left empty" do
    save(mark_letters: "nub", mark_color: "magenta")
    save(mark_letters: "", mark_color: "magenta")

    expect(switcher_mark.text).to eq("CN")
  end

  it "refuses one letter or a color that is not in the list, and says why" do
    save(mark_letters: "n", mark_color: "red")

    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at_css("[role=alert]").text).to include("Las letras van de 2 a 4.", "El color no existe.")
    expect(cafe.reload).to have_attributes(mark_letters: nil, mark_color: nil)
  end

  it "is its logo once the owner uploads one, everywhere its letters were and in the tab of the browser" do
    save(logo: upload("nube.png", logo))

    expect(switcher_mark["src"]).to eq(favicon)
    get favicon
    expect(response.body.b).to eq(logo)
    expect(response.headers).to include("content-type" => "image/png", "x-content-type-options" => "nosniff")
    expect(response.headers["content-security-policy"]).to include("default-src 'none'", "sandbox")
  end

  it "changes its address with the logo, so no browser shows the one before" do
    save(logo: upload("nube.png", logo))
    before = favicon
    webp = "RIFF\0\0\0\0WEBPVP8X\0\0\0\0\0\0\0\0\xFF\0\0\xFF\0\0".b
    save(logo: upload("nube.webp", webp, "image/webp"))

    expect(favicon).not_to eq(before)
    expect(ProjectLogo.sole).to have_attributes(content_type: "image/webp", data: webp)
  end

  it "is kept by the browser only under the address of what it shows now, so a page from before a change keeps nothing wrong" do
    get edit_project_path(cafe)
    of_letters = favicon
    get of_letters
    expect(response.headers["Cache-Control"]).to include("max-age=604800", "private")

    save(logo: upload("nube.png", logo))
    of_logo = favicon
    get of_letters
    expect(response.headers["Cache-Control"]).to include("no-store")
    get of_logo
    expect(response.headers["Cache-Control"]).to include("max-age=604800", "private")
  end

  it "goes back to its letters when the logo is removed, and keeps nothing of it" do
    save(logo: upload("nube.png", logo))
    save(remove_logo: "1")

    expect(switcher_mark.text).to eq("CN")
    expect(ProjectLogo.count).to eq(0)
  end

  it "refuses what is not a PNG or a WebP by its bytes, what is over 1 MB and an empty file, and keeps the logo that was there" do
    save(logo: upload("nube.png", logo))
    { upload("dibujo.png", TestImages::SVG) => "PNG o WebP", upload("foto.png", TestImages::JPEG) => "PNG o WebP",
      upload("grande.png", logo + ("\0" * ProjectLogo::LARGEST)) => "hasta 1 MB", upload("vacio.png", "") => "está vacío" }.each do |file, reason|
      save(logo: file)
      expect(problem).to include(reason)
    end

    expect(ProjectLogo.sole.data).to eq(logo)
  end

  it "saves nothing of the settings when its logo is refused, and keeps what was written on the page" do
    save(name: "Nube", mark_letters: "nub", logo: upload("ancho.png", TestImages.png(256, 128)))

    expect(page.at_css("#project_name")["value"]).to eq("Nube")
    expect(page.at_css("#project_mark_letters")["value"]).to eq("nub")
    expect(cafe.reload).to have_attributes(name: "Cafetería Nube", mark_letters: nil, logo_version: nil)
  end

  it "says that a good logo has to be chosen again when something else was refused" do
    save(name: "", logo: upload("nube.png", logo))

    expect(problem).to include("El logo no se guardó")
    expect(ProjectLogo.count).to eq(0)
  end

  it "keeps the choice to remove the logo when something else was refused" do
    save(logo: upload("nube.png", logo))
    save(name: "", remove_logo: "1")

    expect(page.at_css("#project_remove_logo")["checked"]).to be_present
    expect(ProjectLogo.count).to eq(1)
  end

  it "keeps the logo when the settings are saved without choosing another" do
    save(logo: upload("nube.png", logo))
    save(starting_velocity: 7)

    expect(cafe.reload.starting_velocity).to eq(7)
    expect(ProjectLogo.sole.data).to eq(logo)
  end

  it "refuses a logo that is not square, or whose side is not from 128 to 1024 px, and takes both ends" do
    { [ 256, 128 ] => "es cuadrado", [ 127 ] => "de 128 a 1024 px", [ 1025 ] => "de 128 a 1024 px" }.each do |sides, reason|
      save(logo: upload("nube.png", TestImages.png(*sides)))
      expect(problem).to include(reason)
    end
    expect(ProjectLogo.count).to eq(0)

    [ 128, 1024 ].each { |side| save(logo: upload("nube.png", TestImages.png(side))) }
    expect(ProjectLogo.sole.data).to eq(TestImages.png(1024))
  end

  it "has a drawing of its letters for the tab of the browser, with two of them at most" do
    save(mark_letters: "nube", mark_color: "blue")
    get favicon

    expect(response.media_type).to eq("image/svg+xml")
    expect(Nokogiri::XML(response.body).text).to eq("NU")
  end

  it "keeps the icon of the app where no project is open" do
    cafe
    get root_path

    expect(favicon).to eq("/icon.svg")
  end

  it "tells apart the projects of a list of several" do
    huerto = create_project(name: "Huerto")
    [ cafe, huerto ].each { |project| take(add_story(project), "start") }
    huerto.put_logo(TestImages::PNG)
    get root_path

    expect(page.css(".row-project").map { |link| link.at_css(".project-mark").name }).to contain_exactly("svg", "img")
    expect(page.css(".row-project").map { |link| link.at_css(".marked-name").text }).to contain_exactly("Cafetería Nube", "Huerto")
  end

  it "is only for a logged-in session" do
    cafe.put_logo(TestImages::PNG)
    delete session_path
    get project_mark_path(cafe)

    expect(response).not_to have_http_status(:ok)
    expect(response.body.b).not_to include(TestImages::PNG)
  end
end
