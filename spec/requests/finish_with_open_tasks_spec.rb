require "rails_helper"

RSpec.describe "Finish with open tasks", type: :request do
  let(:project) { create_project(starting_velocity: 8) }
  let!(:story) { take(add_story(project, "Repetir el último pedido"), "start") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def finish_form = page.at_css("form[action='#{finish_story_path(story)}']:not(:has(input[name=despite_open_tasks]))")
  def dialog = page.at_css("[role=alertdialog]")
  def finish(from:)
    get from
    submit(finish_form, { _method: "patch" })
  end

  it "asks once, with the task that is left, and changes nothing yet" do
    run(:AddTasks, story.id, text: "[x] Copiar el pedido al carrito\nAvisar si un producto está agotado")
    finish(from: page_of(story))

    expect(request.fullpath).to eq(page_of(story, finishing: story.id))
    expect(dialog.at_css("h2").text).to eq("Queda una tarea sin terminar")
    expect(dialog.at_css("p").text.squish).to eq("Falta «Avisar si un producto está agotado» en ##{story.number} Repetir el último pedido.")
    expect(dialog.css(".dialog-buttons > *").map { |button| button.text.squish }).to eq([ "Finish sin esa tarea", "Seguir trabajando" ])
    expect(page.text).not_to include("Le quedan tareas")
    expect(story.reload.state).to eq("started")
  end

  it "asks once when the story is also in the search, and outside the panels, which a narrow window hides" do
    run(:AddTasks, story.id, text: "Uno")
    post search_path, params: { text: "pedido", project_id: project.id }, headers: { "Referer" => project_url(project) }
    get project_path(project, searching: 1, finishing: story.id)

    expect(page.css(".row").map(&:text).grep(/Repetir el último pedido/).size).to eq(2)
    expect(page.css("[role=alertdialog]").size).to eq(1)
    expect(dialog.ancestors(".board")).to be_empty
  end

  it "finishes without those tasks when the owner says so, and stops asking" do
    run(:AddTasks, story.id, text: "Uno\nDos")
    finish(from: page_of(story))

    expect(dialog.at_css("h2").text).to eq("Quedan 2 tareas sin terminar")
    expect(dialog.css("li").map(&:text)).to eq(%w[Uno Dos])
    submit(dialog.at_css("form"), { _method: "patch", despite_open_tasks: "1" })

    expect(story.reload.state).to eq("finished")
    expect(request.fullpath).to eq(page_of(story))
    expect(dialog).to be_nil
  end

  it "goes back to the same screen to keep working" do
    run(:AddTasks, story.id, text: "Uno")
    finish(from: project_path(project, open: story.id))

    expect(request.fullpath).to eq(project_path(project, open: story.id, finishing: story.id))
    expect(dialog.at_css("a")["href"]).to eq(project_path(project, open: story.id))
  end

  it "leaves nothing behind the question within reach of the keyboard, only while it asks" do
    run(:AddTasks, story.id, text: "Uno")
    finish(from: project_path(project, open: story.id))

    expect(page.css(".top-bar[inert], .shell[inert]").size).to eq(2)
    expect(dialog.ancestors("[inert]")).to be_empty

    get dialog.at_css("a")["href"]
    expect(page.css("[inert]")).to be_empty
  end

  it "asks on the story's own page when the browser does not say where it came from" do
    run(:AddTasks, story.id, text: "Uno")
    patch finish_story_path(story)

    expect(response).to redirect_to(page_of(story, finishing: story.id))
  end

  it "finishes at once when every task is done, or there are none" do
    run(:AddTasks, story.id, text: "[x] Uno")
    finish(from: page_of(story))

    expect(story.reload.state).to eq("finished")
    expect(dialog).to be_nil
  end

  it "asks from a search as well" do
    run(:AddTasks, story.id, text: "Uno")
    post search_path, params: { text: "pedido" }
    finish(from: search_path)

    expect(dialog.at_css("h2").text).to eq("Queda una tarea sin terminar")
  end

  it "asks no more once the tasks are done elsewhere" do
    task = run(:AddTasks, story.id, text: "Uno").value!.data.fetch("task_ids").first
    run(:CheckTask, task, done: true)
    get page_of(story, finishing: story.id)

    expect(dialog).to be_nil
    expect(page.css("[inert]")).to be_empty
  end
end
