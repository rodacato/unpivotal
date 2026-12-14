require "rails_helper"

RSpec.describe "A body that is too large", type: :request do
  def send_json(path, size) = post(path, params: { "id" => "7" * size }.to_json, headers: { "Content-Type" => "application/json" })

  def send_file(size)
    Tempfile.create([ "tablero", ".json" ]) do |file|
      file.write("x" * size)
      file.flush
      post imports_path, params: { file: Rack::Test::UploadedFile.new(file.path, "application/json") }
    end
  end

  it "is refused at every address, with a sentence that the page can show" do
    [ "/mcp", session_path, imports_path, imports_path(format: :json) ].each do |path|
      send_json(path, 1.megabyte)

      expect(response).to have_http_status(:content_too_large)
      expect(response.parsed_body["message"]).to include("es demasiado grande")
    end
  end

  it "has room only for a file where a board is imported" do
    create_owner
    log_in
    send_file(2.megabytes)
    expect(page.text).to include("Ese archivo no es JSON")
    send_file(10.megabytes + 1)
    expect(page.text).to include("El archivo pasa de 10 MB.")
    send_file(11.megabytes)
    expect(response).to have_http_status(:content_too_large)

    post imports_path, params: "a" * 2.megabytes, headers: { "Content-Type" => "multipart/form-data" }
    expect(response).to have_http_status(:content_too_large)
    field = "--x\r\nContent-Disposition: form-data; name=\"file\"\r\n\r\n#{"a" * 2.megabytes}\r\n--x--\r\n"
    expect { post imports_path, params: field, headers: { "Content-Type" => "multipart/form-data; boundary=x" } }.to raise_error(Rack::Multipart::Error, /limit/i)
  end

  it "leaves room to correct a long text, which travels twice, and for a long note" do
    create_owner
    log_in
    long = "á" * 100_000
    story = add_story(create_project, description: long)
    patch story_path(story), params: { field: "description", text: long.chop, was: long }.to_json, headers: { "Content-Type" => "application/json" }
    post story_notes_path(story), params: { body: long }

    expect(story.reload.description.size).to eq(99_999)
    expect(story.notes.first.body.size).to eq(100_000)
  end
end
