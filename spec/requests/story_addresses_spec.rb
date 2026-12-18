require "rails_helper"

RSpec.describe "The address of a story's page", type: :request do
  let(:cafe) { create_project(starting_velocity: 8) }
  let(:shop) { create_project(name: "Tienda en línea") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def move_to(story, project)
    get page_of(story)
    form = page.css("form[action='#{project_story_path(story)}']").find { |each| each.at_css("input[name=project_id]")["value"] == project.id.to_s }
    submit(form, form.css("input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] })
  end

  it "carries the project and the number the story shows, not its id" do
    3.times { add_story(shop, "Catálogo") }
    story = add_story(cafe, "Pagar con tarjeta guardada")

    get page_of(story)

    expect(request.path).to eq("/projects/#{cafe.id}/stories/#{story.number}")
    expect(story.number).not_to eq(story.id)
    expect(page.at_css("h1, .story-title, textarea[name=text]")).to be_present
    expect(response.body).to include("Pagar con tarjeta guardada")
  end

  it "opens the same page from the old address by id, keeping what it asked, by a redirect no browser keeps" do
    story = add_story(cafe, "Pagar con tarjeta guardada")

    get "/stories/#{story.id}?rejecting=#{story.id}"

    expect(response).to have_http_status(:found)
    expect(response).to redirect_to(page_of(story, rejecting: story.id))
  end

  it "keeps the old address on its own host, whatever its query says" do
    story = add_story(cafe, "Pagar con tarjeta guardada")

    get "/stories/#{story.id}?script_name=//elsewhere.example"

    expect(response).to have_http_status(:found)
    expect(response.location).to eq("http://www.example.com#{page_of(story)}?script_name=//elsewhere.example")
  end

  it "leads the number a story left behind to the project it went to" do
    add_story(shop, "Catálogo")
    story = add_story(cafe, "Pagar con tarjeta guardada", panel: "icebox", points: nil)
    old_number = story.number

    move_to(story, shop)
    get "/projects/#{cafe.id}/stories/#{old_number}"

    expect(response).to have_http_status(:found)
    expect(response).to redirect_to(page_of(story.reload))
    expect(story.project).to eq(shop)
  end

  it "keeps the notice of a move made from the story's page, and its Deshacer opens the page where the story is again" do
    add_story(shop, "Catálogo")
    story = add_story(cafe, "Pagar con tarjeta guardada", panel: "icebox", points: nil)
    old_number = story.number

    move_to(story, shop)

    expect(request.path).to eq(page_of(story.reload))
    expect(notice).to include("Deshacer")

    press("Deshacer", inside: page.at_css("#notice"))

    expect(response).to have_http_status(:ok)
    expect(request.path).to eq("/projects/#{cafe.id}/stories/#{old_number}")
  end

  it "answers a number that no story of the project has, nor left, as a story that does not exist" do
    elsewhere = add_story(shop, "Catálogo")

    [ "/projects/#{cafe.id}/stories/#{elsewhere.number}", "/projects/#{cafe.id}/stories/999", "/stories/999999" ].each do |path|
      get path
      expect(response).to have_http_status(:not_found), path
    end
  end

  it "takes a session that is not logged in to the login, and says nothing of the story" do
    story = add_story(cafe, "Pagar con tarjeta guardada")
    delete session_path

    [ page_of(story), "/stories/#{story.id}" ].each do |path|
      get path
      expect(response).to redirect_to(new_session_path)
    end
  end
end
