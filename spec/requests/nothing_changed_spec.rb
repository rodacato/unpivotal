require "rails_helper"

RSpec.describe "Asking for what a story already has", type: :request do
  let(:project) { create_project }
  let(:story) { add_story(project, "Pagar con tarjeta") }

  before do
    create_owner
    log_in
    travel_to BoardHelper::THURSDAY
  end

  # The field starts again by the name of its form, as when something was saved.
  def said = [ notice, page.at_css("#notice [data-controller=notice]")&.[]("data-notice-emptied-value") ]

  it "says so and empties the field of a label, of a blocker and of a story for an epic" do
    epic = project.epics.create!(name: "Pagos", position: 1)
    blocking = add_story(project, "Guardar la tarjeta")
    run(:AddLabel, story.id, text: "pagos")
    run(:BlockBy, story.id, blocking_id: blocking.id)
    run(:ChangeEpic, story.id, epic_id: epic.id)

    get page_of(story)
    submit(page.at_css("#label-add-#{story.id}"), { name: "Pagos" })
    expect(said).to match([ start_with("Ya estaba así."), "label-add-#{story.id}" ])

    submit(page.at_css("#block-#{story.id}"), { reason: "##{blocking.number}" })
    expect(said).to match([ start_with("Ya estaba así."), "block-#{story.id}" ])

    get project_path(project, epic: epic.id)
    patch bring_project_epic_path(project, epic), params: { story: "##{story.number}" }, headers: { "Referer" => "http://www.example.com#{project_path(project)}" }
    follow_redirect!
    expect(said).to match([ start_with("Ya estaba así."), "epic-bring-#{epic.id}" ])
  end
end
