require "rails_helper"

RSpec.describe "The tasks of a story", type: :request do
  let(:project) { create_project(starting_velocity: 8) }
  let!(:story) { take(add_story(project, "Repetir el último pedido"), "start") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def add(text, from: page_of(story))
    get from
    submit(page.at_css("#tasks-of-#{story.id}"), { text: })
  end

  def tasks = page.css(".task").map { |row| [ row.at_css("input[type=checkbox]")["checked"].present?, row.at_css(".task-body").text ] }
  def count = page.at_css(".task-count")&.text
  def check_form(body) = page.css(".task").find { |row| row.at_css(".task-body").text == body }.at_css("form.task-check")
  def history = page.css(".history li > span").map { |line| line.text.squish }

  it "makes one task per line of a pasted list, without its markers, and an x makes it done" do
    add("- Mostrar el último pedido en el inicio\n- [x] Copiar el pedido al carrito\n\n1. [ ] Avisar si un producto está agotado\n")

    expect(notice).to include("tiene tareas nuevas.")
    expect(page.at_css("[data-notice-emptied-value]")["data-notice-emptied-value"]).to eq("tasks-of-#{story.id}")
    expect(tasks).to eq([ [ false, "Mostrar el último pedido en el inicio" ], [ true, "Copiar el pedido al carrito" ], [ false, "Avisar si un producto está agotado" ] ])
    expect(count).to eq("(1/3)")
  end

  it "adds new tasks after the ones the story has" do
    run(:AddTasks, story.id, text: "Primera\nSegunda")
    add("Tercera")

    expect(tasks.map(&:last)).to eq(%w[Primera Segunda Tercera])
  end

  it "says nothing of tasks while there are none, and has a bar that opens the field to add them, with its button" do
    get page_of(story)

    expect(page.at_css(".task-head").text.squish).to eq("Tareas")
    field = page.at_css("#tasks-of-#{story.id} textarea")
    expect(field["placeholder"]).to eq("Nueva tarea")
    expect(page.at_css("#tasks-of-#{story.id} [type=submit]")["value"]).to eq("Agregar")
    bar = page.at_css("#tasks-of-#{story.id}").parent
    expect([ bar.name, bar.at_css("> summary").text ]).to eq([ "details", "Agregar tarea" ])
  end

  it "shows them in the open story too, with the field at the end" do
    run(:AddTasks, story.id, text: "[x] Uno\n[x] Dos\nTres")
    add("Cuatro", from: project_path(project, open: story.id))

    expect(page.at_css("#open-#{story.id} .task-head").text.squish).to eq("Tareas (2/4)")
    expect(page.css("#open-#{story.id} .task-body").map(&:text)).to eq(%w[Uno Dos Tres Cuatro])
    expect(page.at_css("#open-#{story.id} .tasks").next_element.at_css("> form")["id"]).to eq("tasks-of-#{story.id}")
  end

  it "corrects and removes a task with icons that say what they do" do
    run(:AddTasks, story.id, text: "Uno")
    get page_of(story)

    names = page.css(".task .tool").map { [ it["aria-label"], it["data-tip"] ] }
    expect(names).to eq([ [ "Corregir la tarea: Uno", "Corregir" ], [ "Quitar la tarea: Uno", "Quitar" ] ])
  end

  it "checks a task and opens it again, and the history tells both" do
    run(:AddTasks, story.id, text: "Copiar el pedido al carrito")
    get page_of(story)

    submit(check_form("Copiar el pedido al carrito"), { _method: "patch", done: "1" })
    expect(tasks).to eq([ [ true, "Copiar el pedido al carrito" ] ])
    expect(notice).to include("tiene una tarea lista.")

    submit(check_form("Copiar el pedido al carrito"), { _method: "patch", done: "0" })
    expect(tasks).to eq([ [ false, "Copiar el pedido al carrito" ] ])
    expect(history.first(3)).to eq([ "Tarea reabierta: Copiar el pedido al carrito", "Tarea lista: Copiar el pedido al carrito", "Tarea nueva: 1" ])
  end

  it "writes nothing when a task already was so" do
    run(:AddTasks, story.id, text: "[x] Uno")
    get page_of(story)

    expect { submit(check_form("Uno"), { _method: "patch", done: "1" }) }.not_to change(Event, :count)
    expect(notice).to be_empty
  end

  it "corrects a task, and the history names it as it is now" do
    run(:AddTasks, story.id, text: "Copiar el pedido")
    get page_of(story)
    submit(page.at_css(".task-correct form"), { _method: "patch", was: "Copiar el pedido", body: "Copiar el pedido al carrito" })

    expect(tasks).to eq([ [ false, "Copiar el pedido al carrito" ] ])
    expect(history.first(2)).to eq([ "Tarea corregida: Copiar el pedido al carrito", "Tarea nueva: 1" ])
  end

  it "keeps the same correction open when the task changed in another window, and overwrites nothing" do
    run(:AddTasks, story.id, text: "original")
    get page_of(story)
    form = page.at_css(".task-correct form")
    id = page.at_css(".task-correct")["id"]
    travel 1.second
    run(:CorrectTask, story.tasks.first.id, body: "de la otra ventana", was: "original")
    submit(form, { _method: "patch", was: "original", body: "mía", version: form.at_css("[name=version]")["value"] })

    expect(notice).to include("Este texto cambió en otra ventana.")
    expect(page.at_css(".task-correct[open]")["id"]).to eq(id)
    expect(story.tasks.map(&:body)).to eq([ "de la otra ventana" ])
  end

  it "keeps a correction that is open, with what it holds, when its task is checked" do
    run(:AddTasks, story.id, text: "Copiar el pedido")
    get page_of(story)
    correction = page.at_css(".task-correct")
    field = correction.at_css("input[name=body]")["id"]
    travel 1.second
    submit(check_form("Copiar el pedido"), { _method: "patch", done: "1" })

    expect(tasks).to eq([ [ true, "Copiar el pedido" ] ])
    expect(page.at_css(".task-correct")["id"]).to eq(correction["id"])
    expect(page.at_css(".task-correct input[name=body]")["id"]).to eq(field)
  end

  it "says that a task removed in another window is gone, and stays on the board" do
    run(:AddTasks, story.id, text: "Uno\nDos")
    get project_path(project, open: story.id)
    form = check_form("Uno")
    run(:RemoveTask, story.tasks.first.id)
    submit(form, { _method: "patch", done: "1" })

    expect(response).to have_http_status(:ok)
    expect(request.path).to eq(project_path(project))
    expect(notice).to include("Esa tarea ya no está.")
    expect(tasks).to eq([ [ false, "Dos" ] ])
  end

  it "removes a task, and the history keeps its text" do
    run(:AddTasks, story.id, text: "Uno\nDos")
    get page_of(story)
    run(:CheckTask, story.tasks.first.id, done: true)
    press("Quitar la tarea: Uno")

    expect(tasks).to eq([ [ false, "Dos" ] ])
    expect(count).to eq("(0/1)")
    expect(history.first(2)).to eq([ "Tarea quitada: Uno", "Tarea lista: Uno" ])
  end

  it "refuses an empty list, more than 50 tasks at once, and a task over 250 characters, and adds none" do
    { " \n- " => "Escribe al menos una tarea.",
      (1..51).map { |n| "Tarea #{n}" }.join("\n") => "Son más de 50 tareas.",
      "Corta\n#{"a" * 251}" => "Una tarea pasa de 250 caracteres." }.each do |text, said|
      add(text)
      expect(notice).to include(said)
    end
    expect(story.tasks).to be_empty
    expect(page.at_css("#task-text-#{story.id}")["maxlength"].to_i).to be >= 50 * 251
  end

  it "takes no task in an archived story, and shows its tasks without a way to change them" do
    run(:AddTasks, story.id, text: "Uno")
    get page_of(story)
    form = check_form("Uno")
    run(:Archive, story.id)

    expect { submit(form, { _method: "patch", done: "1" }) }.not_to change(Event, :count)
    expect(notice).to include("Está archivada.")
    expect(page.at_css(".task input[type=checkbox]")["disabled"]).to be_present
    expect(page.css(".task-add-form, .task-correct, .task button")).to be_empty
    expect(run(:AddTasks, story.id, text: "Dos")).to refused(:archived)
  end

  it "shows the text of a task as it was written, not as markdown" do
    run(:AddTasks, story.id, text: "Revisar **el total** <b>ya</b>")
    get page_of(story)

    expect(page.at_css(".task-body").inner_html).to eq("Revisar **el total** &lt;b&gt;ya&lt;/b&gt;")
  end

  it "counts a finished task as progress in the summary and where the owner left off" do
    other = take(add_story(project, "Pagar con tarjeta"), "start", now: BoardHelper::THURSDAY + 30.minutes)
    run(:AddTasks, story.id, text: "Uno")
    run(:CheckTask, story.tasks.first.id, done: true, now: BoardHelper::THURSDAY + 1.hour)

    get project_path(project)
    expect(page.at_css(".left-off").text.squish).to eq("Dónde me quedé: ##{story.number} · hoy 11:00")
    get summary_path(day: "2026-12-10")
    expect(page.at_css("section.panel").text.squish).to include("#{story.title} Cafetería Nube Start · Tarea", "#{other.title} Cafetería Nube Start")
  end

  it "does not count adding, correcting or removing a task as progress" do
    quiet = add_story(project, "Sin avance")
    run(:AddTasks, quiet.id, text: "Uno")
    run(:CorrectTask, quiet.tasks.first.id, body: "Otro", was: "Uno")
    run(:RemoveTask, quiet.tasks.first.id)
    get summary_path(day: "2026-12-10")

    expect(page.at_css("section.panel").text).not_to include("Sin avance")
  end
end
