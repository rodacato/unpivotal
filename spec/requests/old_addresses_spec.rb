require "rails_helper"

RSpec.describe "Old Spanish addresses", type: :request do
  let(:project) { create_project }
  let(:story) { add_story(project) }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  it "sends a saved story to its English address for good" do
    get "/historias/#{story.id}"

    expect(response).to have_http_status(:moved_permanently)
    expect(response).to redirect_to(story_path(story))
  end

  it "sends a saved project to its English address for good" do
    get "/proyectos/#{project.id}"

    expect(response).to have_http_status(:moved_permanently)
    expect(response).to redirect_to(project_path(project))
  end

  it "sends the settings of a project to its edit page" do
    get "/proyectos/#{project.id}/ajustes"

    expect(response).to have_http_status(:moved_permanently)
    expect(response).to redirect_to(edit_project_path(project))
  end

  it "sends Lado a lado to the side by side page" do
    get "/lado-a-lado"

    expect(response).to have_http_status(:moved_permanently)
    expect(response).to redirect_to(side_by_side_path)
  end

  it "sends the summary to its English address" do
    get "/resumen"

    expect(response).to have_http_status(:moved_permanently)
    expect(response).to redirect_to(summary_path)
  end

  it "does not take a word for the id of a story" do
    get "/historias/nueva"

    expect(response).to have_http_status(:not_found)
  end
end
