require "rails_helper"

RSpec.describe "A number of one", type: :request do
  before do
    create_owner
    log_in
    travel_to BoardHelper::THURSDAY
  end

  it "is told in the singular, in Current, in Done and in what moved" do
    project = create_project(starting_velocity: 3)
    take(add_story(project, "Aceptada", points: 1), "start", "finish", "deliver", "accept")
    take(add_story(project, "Abierta", points: 1), "start")
    get project_path(project)
    expect(panel("Current").at_css(".band-points").text).to eq("1 aceptado · 1 por terminar · cabe 1 más")

    travel_to BoardHelper::THURSDAY + 1.week
    project.update!(open_panels: %w[done])
    get project_path(project)
    expect(panel("Done").at_css(".band-points").text).to eq("1 aceptado")
    expect(I18n.t("shifts.more", count: 1)).to eq("Y 1 más cambió de iteración.")
  end
end
