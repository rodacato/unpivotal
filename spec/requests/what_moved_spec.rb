require "rails_helper"

# This week (7–13 dic) is iteration 1. With a velocity of 8: a and b fill iteration 2, c, d and e fill iteration 3.
RSpec.describe "What moved after a change", type: :request do
  let(:project) { create_project(starting_velocity: 8) }
  let!(:a) { add_story(project, "Avisar cuando el pedido está listo", points: 5) }
  let!(:b) { add_story(project, "Cancelar un pedido", points: 3) }
  let!(:c) { add_story(project, "Historial de pedidos", points: 3) }
  let!(:d) { add_story(project, "Propina sugerida", points: 2) }
  let!(:e) { add_story(project, "Cupones de bienvenida", points: 3) }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def change(path, **fields)
    get project_path(project)
    patch path, params: fields, headers: { "Referer" => "http://www.example.com#{project_path(project)}" }
    follow_redirect!
  end

  def mark(story) = row(story).at_css(".row-shifted")&.text

  it "says where the moved story went and which one it pushed, as on the reference screen" do
    idea = add_story(project, "Programa de puntos", panel: "icebox", points: 3)
    change(move_story_path(idea), list: "backlog", place: d.id)

    expect(notice).to include("##{idea.number} pasó al Backlog. ##{e.number} pasó a la 4.")
    expect(page.at_css("#notice button.notice-undo")&.text).to eq("Deshacer")
    expect([ mark(idea), mark(e), mark(d) ]).to eq([ "Recién movida", "Pasó a esta semana", nil ])
  end

  it "says the iteration of a story moved inside the Backlog, which the notice does not say otherwise" do
    change(move_story_path(e), list: "backlog", place: "top")

    expect(notice).to include("##{e.number} pasó a la iteración 2. ##{b.number} pasó a la 3.")
    expect(mark(e)).to eq("Recién movida")
  end

  it "tells the stories that new points pushed, and nothing of the story that kept its week" do
    change(estimate_story_path(a), points: 8)

    expect(notice).to include("##{a.number} quedó en 8 puntos. ##{b.number} pasó a la 3. ##{e.number} pasó a la 4.")
    expect(notice).not_to include("iteración")
  end

  it "says only what happened when no story changed iteration" do
    change(move_story_path(b), list: "backlog", place: :top)

    expect(notice).not_to include("pasó a la", "entró a")
    expect(page.css(".row-shifted")).to be_empty
  end

  it "numbers iterations by the moved story's project, also from Lado a lado" do
    older = create_project(name: "Tienda en línea", began_on: Date.new(2026, 11, 30), starting_velocity: 8)
    first = add_story(older, "Abrir la caja", points: 5)
    pushed = add_story(older, "Cerrar la caja", points: 3)
    get side_by_side_path
    patch estimate_story_path(first), params: { points: 8 }, headers: { "Referer" => "http://www.example.com#{side_by_side_path}" }
    follow_redirect!

    expect(notice).to include("##{pushed.number} pasó a la 4.")
  end

  it "tells the first three, and how many more" do
    idea = add_story(project, "Al principio", panel: "icebox", points: 8)
    change(move_story_path(idea), list: "backlog", place: "top")

    expect(notice).to match(/pasó a la .*pasó a la .*pasó a la .*Y \d+ más cambiaron de iteración\./)
  end
end
