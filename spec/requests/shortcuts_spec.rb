require "rails_helper"

# The keys themselves run in the browser. These examples hold what they act on, so a change to a page cannot leave a key
# pointing at nothing.
RSpec.describe "Keyboard shortcuts", type: :request do
  let(:cafe) { create_project }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def shortcuts = page.at_css("dialog#shortcuts")
  def lines = shortcuts.css(".shortcut").map { |line| [ line.at_css("dt").text, line.css("kbd").map(&:text) ] }

  it "lists every key on a screen of its own, as the reference draws it" do
    get project_path(cafe)

    expect(shortcuts.at_css("h2").text).to eq("Atajos de teclado")
    expect(lines).to eq([
      [ "Nueva historia", [ "a" ] ], [ "Buscar", [ "/" ] ], [ "Ir a la siguiente historia", [ "Tab" ] ],
      [ "Tomar o soltar la historia", [ "Espacio" ] ], [ "Moverla de lugar", [ "↑", "↓" ] ], [ "Elegirla con otras", [ "x" ] ], [ "Abrir la historia", [ "Enter" ] ],
      [ "Cerrar lo que está abierto", [ "Esc" ] ],
      [ "Ir a un proyecto, página o historia", [ "p" ] ], [ "Lo mismo, también al escribir", [ "⌘/Ctrl", "k" ] ],
      [ "Mi trabajo", %w[Shift w] ], [ "Current", %w[Shift c] ], [ "Backlog", %w[Shift b] ], [ "Icebox", %w[Shift i] ],
      [ "Done", %w[Shift d] ], [ "Epics", %w[Shift e] ], [ "Esta ayuda", [ "?" ] ]
    ])
    expect(shortcuts.at_css("form[method=dialog] button").text).to eq("Cerrar")
  end

  it "explains in one line each word that a newcomer does not know" do
    get project_path(cafe)

    words = shortcuts.css(".shortcuts-words .word").to_h { |word| [ word.at_css("dt").text, word.at_css("dd").text.strip ] }
    expect(shortcuts.at_css(".shortcuts-words h3").text).to eq("Palabras")
    expect(words.keys).to eq([ "Espacio", "Icebox", "Current", "Backlog", "Velocidad inicial", "Aprendizaje", "Bloqueada",
                               "Traer lo que cabe", "Archivar" ])
    expect(words.values).to all(be_present)
  end

  it "marks what a, p, / and Shift w act on, on the board and on a story" do
    story = add_story(cafe)

    [ project_path(cafe), page_of(story) ].each do |path|
      get path
      expect(page.at_css("[data-shortcut=a]").text).to eq("+ Nueva historia")
      expect(page.at_css("#switcher[popover] #finder-text")).to be_present
      expect(page.at_css("[data-shortcut='/']")["name"]).to eq("text")
      expect(page.at_css("[data-shortcut=W]")["href"]).to eq(root_path)
    end
  end

  it "makes each story one stop of Tab, wherever stories are listed" do
    story = add_story(cafe)
    run(:Start, story.id)

    get project_path(cafe)
    expect(page.at_css("#story-#{story.id}")["tabindex"]).to eq("0")
    get root_path
    expect(page.at_css("#story-#{story.id}")["tabindex"]).to eq("0")
  end

  it "folds every form opened inside a story but the notes and the labels, which are always there" do
    story = add_story(cafe)
    run(:WriteNote, story.id, body: "Una nota")
    run(:AddTasks, story.id, text: "Una tarea")
    get project_path(cafe, open: story.id)

    opened = page.at_css("#open-#{story.id}").css("form").select { |form| form.at_css("input[type=text], textarea") }
    folded = opened.map { |form| form.ancestors("details").first&.[]("class") }
    expect(folded.compact).to include("blocker-add add-bar", "task-add add-bar", "note-correct", "task-correct")
    expect(opened.zip(folded).filter_map { |form, fold| form["action"] unless fold })
      .to contain_exactly(story_notes_path(story), story_label_path(story))
  end

  it "gives the reason to reject a way out that Esc takes" do
    story = add_story(cafe)
    %i[Start Finish Deliver].each { |step| run(step, story.id) }
    get project_path(cafe, open: story.id, rejecting: story.id)

    way = page.at_css("form#reject-#{story.id} [data-dismiss]")
    expect(way.text).to eq("Cancelar")
    expect(way["href"]).to include("open=#{story.id}")
    expect(way["href"]).not_to include("rejecting")
  end

  it "names each panel that Shift and a letter open, in the sidebar and in the rail" do
    get project_path(cafe)

    expect(page.css(".sidebar-toggles [data-panel]").map { |item| item["data-panel"] }).to eq(Project::PANELS)
    expect(page.css(".sidebar-one [data-panel]").map { |item| item["data-panel"] }).to eq(Project::PANELS)
    expect(page.css("section.panel[tabindex='-1']").map { |panel| panel["id"] }).to eq(%w[panel-current panel-backlog panel-icebox])
  end
end
