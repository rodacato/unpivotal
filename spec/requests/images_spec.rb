require "rails_helper"

RSpec.describe "Images of a story", type: :request do
  let(:cafe) { create_project }
  let(:story) { add_story(cafe, "Repetir el último pedido") }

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

  def send_images(*files)
    get story_path(story)
    form = page.at_css("form.image-add")
    submit(form, form.css("input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }.merge("images" => files))
  end

  def shown = page.css(".image .image-name span").map(&:text)
  def history = page.css(".history li > span").map { |line| line.text.squish }

  it "adds several images chosen at once, shows each with its name, and tells it in the history" do
    send_images(upload("boceto-inicio.png", TestImages::PNG), upload("foto.jpg", TestImages::JPEG, "image/jpeg"))

    expect(shown).to eq(%w[boceto-inicio.png foto.jpg])
    expect(history.first(2)).to eq([ "Imagen nueva: foto.jpg", "Imagen nueva: boceto-inicio.png" ])
    expect(page.at_css(".image-drop").text.squish).to eq("Arrastra, pega o elige una imagen PNG, JPEG, WebP o GIF, hasta 10 MB")
  end

  it "saves none of the images sent together when one of them is refused" do
    send_images(upload("boceto.png", TestImages::PNG), upload("dibujo.svg", TestImages::SVG, "image/svg+xml"))

    expect(notice).to start_with("Solo se aceptan imágenes PNG, JPEG, WebP o GIF.")
    expect(Image.count).to eq(0)
  end

  it "takes the kind from the bytes, and refuses an SVG or a page that says it is a PNG" do
    send_images(upload("dibujo.png", TestImages::SVG))
    expect(notice).to start_with("Solo se aceptan imágenes PNG, JPEG, WebP o GIF.")

    send_images(upload("pagina.png", TestImages::PAGE))
    expect(Image.count).to eq(0)

    send_images(upload("sin-extension", TestImages::WEBP, "application/octet-stream"))
    expect(Image.last.content_type).to eq("image/webp")
  end

  it "refuses an image over 10 MB without saving it, and asks for one when none came" do
    send_images(upload("enorme.png", TestImages::PNG + ("\0" * Stories::Domain::Images::LARGEST)))
    expect(notice).to start_with("Una imagen llega hasta 10 MB.")
    expect(Image.count).to eq(0)

    send_images
    expect(notice).to start_with("Elige una imagen.")
  end

  it "takes an image of several MB, beyond what a text may weigh" do
    send_images(upload("captura.png", TestImages::PNG + ("\0" * 3.megabytes)))

    expect(Image.sole.byte_size).to eq(TestImages::PNG.bytesize + 3.megabytes)
  end

  it "serves an image only to a logged-in session, as an image whose content runs nothing and that no cache keeps" do
    send_images(upload("boceto.png", TestImages::PNG))
    image = Image.last

    get image_path(image)
    expect(response.body.b).to eq(TestImages::PNG)
    expect(response.headers).to include("content-type" => "image/png", "cache-control" => "private, no-store", "x-content-type-options" => "nosniff")
    expect(response.headers["content-security-policy"]).to include("default-src 'none'", "sandbox")

    delete session_path
    get image_path(image)
    expect(response).not_to have_http_status(:ok)
    expect(response.body.b).not_to include(TestImages::PNG)
  end

  it "removes an image with its bytes, and the history keeps only its name" do
    send_images(upload("boceto.png", TestImages::PNG))

    press("Quitar la imagen boceto.png")

    expect(Image.count).to eq(0)
    expect(shown).to be_empty
    expect(history.first).to eq("Imagen quitada: boceto.png")
    expect(Event.where(kind: "image_removed").sole.data.to_s).not_to include(TestImages::PNG)
  end

  it "takes no image in an archived story, and offers no box to add one" do
    get story_path(story)
    form = page.at_css("form.image-add")
    run(:Archive, story.id)

    submit(form, form.css("input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }.merge("images" => [ upload("boceto.png", TestImages::PNG) ]))

    expect(Image.count).to eq(0)
    expect(page.at_css("form.image-add")).to be_nil
  end

  it "leaves its name and bytes out of the logs that production keeps" do
    log = StringIO.new
    Rails.logger.broadcast_to(logger = ActiveSupport::Logger.new(log, level: :info))
    send_images(upload("boceto-secreto.png", TestImages::PNG))
    get image_path(Image.last)
    Rails.logger.stop_broadcasting_to(logger)

    expect(log.string.lines.grep(/boceto-secreto/)).to be_empty
    expect(log.string.b).not_to include(TestImages::PNG.byteslice(16, 16))
  end
end
