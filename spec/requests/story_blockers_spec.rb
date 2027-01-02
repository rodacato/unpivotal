require "rails_helper"

RSpec.describe "A story that waits for another", type: :request do
  let(:project) { create_project(starting_velocity: 8) }
  let!(:blocking) { add_story(project, "Guardar la tarjeta") }
  let!(:story) { add_story(project, "Pagar con la tarjeta guardada") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def block(text, waiting: story)
    get page_of(waiting)
    submit(page.at_css("#block-#{waiting.id}"), { reason: text })
  end

  def blocked_text(waiting = story)
    get project_path(project)
    row(waiting).at_css(".blocked")&.text.to_s.squish
  end

  it "says which story it waits for, offers no Start, and is counted in Bloqueadas" do
    block("##{blocking.number}")
    expect(page.at_css(".history").text.squish).to include("Bloqueada por ##{blocking.number}")

    expect(blocked_text).to eq("Sin Start · Bloqueada por ##{blocking.number}")
    expect(row(story).css("button")).to be_empty
    press("Panel Bloqueadas", inside: page.at_css(".sidebar"))
    expect(panel("Bloqueadas").at_css(".panel-fact").text.squish).to eq("1")
    expect(panel_text("Bloqueadas")).to include(story.title)
    expect(panel_text("Bloqueadas")).not_to include(blocking.title)
  end

  it "leads to the story that it waits for, of its project or another, open or not, and a sentence leads nowhere" do
    other = add_story(create_project(name: "Tienda en línea"), "Cobrar en caja")
    block("##{blocking.number}")
    block("Tienda en línea ##{other.number}")
    block("Falta la contraseña")
    run(:Archive, other.id)

    get page_of(story)
    links = page.css(".blocker a")
    expect(links.to_h { |link| [ link.text, link["href"] ] }).to eq(
      "##{blocking.number} #{blocking.title}" => page_of(blocking), "Tienda en línea ##{other.number} #{other.title}" => page_of(other)
    )
    expect(page.at_css(".blockers").text).to include("Falta la contraseña")

    links.each do |link|
      get link["href"]
      expect(response).to have_http_status(:ok)
    end
  end

  it "says on its page that it has no Start while it is blocked" do
    block("##{blocking.number}")
    get page_of(story)

    expect(page.at_css(".blockers .help").text.squish).to eq("Sin Start mientras siga bloqueada.")
  end

  it "says nothing of Start on a blocked idea of the Icebox, which has no Start either way" do
    idea = add_story(project, "Pagar con vales", panel: "icebox")
    run(:Block, idea.id, reason: "Espera los precios")
    get page_of(idea)

    expect(page.at_css(".blockers .help")).to be_nil
    expect(page.text).not_to include("Sin Start")
  end

  it "says that the blocker only warns once the story has started" do
    take(story, "start")
    block("##{blocking.number}")

    expect(blocked_text).to eq("Bloqueada por ##{blocking.number}")
    get page_of(story)
    expect(page.at_css(".blockers .help").text.squish).to eq("Ya empezó: el bloqueo solo avisa.")
  end

  it "stops waiting when that story is accepted, and waits again if the accept is undone" do
    block("##{blocking.number}")
    take(blocking, "start", "finish", "deliver", "accept")
    expect(blocked_text).to eq("")
    expect(row(story).css("button").map(&:text)).to include("Start")

    get page_of(story)
    expect(page.at_css(".blocker-paused").text.squish).to eq("En pausa: ##{blocking.number} #{blocking.title} ya no está abierta")

    run(:Undo, blocking.events.last.id)
    expect(blocked_text).to eq("Sin Start · Bloqueada por ##{blocking.number}")
  end

  it "stops waiting while that story is archived" do
    block("##{blocking.number}")
    run(:Archive, blocking.id)

    expect(blocked_text).to eq("")
  end

  it "names a story of another project of the space by its project" do
    shop = create_project(name: "Tienda en línea")
    other = add_story(shop, "Abrir la caja")
    block("tienda en línea ##{other.number}")

    expect(blocked_text).to eq("Sin Start · Bloqueada por Tienda en línea ##{other.number}")
  end

  it "refuses a project outside the space, and says which ones there are" do
    far = create_project(name: "Casa", space: "Personal")
    block("Casa ##{add_story(far, "Pintar").number}")

    expect(notice).to include("No hay un proyecto «Casa» en este espacio. Están: Cafetería Nube.")
    expect(story.reload.standing_blockers).to be_empty
  end

  it "refuses a number that no story has, and keeps what was written" do
    block("#999")

    expect(page.text.squish).to include("No hay una historia #999.")
    expect(page.at_css("[data-notice-emptied-value]")).to be_nil
    expect(story.reload.standing_blockers).to be_empty
  end

  it "refuses a cycle, and names the story that closes it" do
    block("##{blocking.number}")
    block("##{story.number}", waiting: blocking)

    expect(page.text.squish).to include("##{story.number} ya espera a esta historia")
    expect(blocking.reload.standing_blockers).to be_empty
  end

  describe "a story added already blocked" do
    def add(blocker, **fields)
      get project_path(project, adding: "backlog")
      submit(page.at_css("form.add"), { panel: "backlog", type: "feature", title: "Repetir el pedido", points: 3, blocker: }.merge(fields))
    end

    def added = project.stories.find_by(title: "Repetir el pedido")

    it "waits for the story that the field names, from the first moment" do
      add("##{blocking.number}")

      expect(page.at_css("[data-notice-emptied-value]")["data-notice-emptied-value"]).to eq("add-backlog")
      expect(blocked_text(added)).to eq("Sin Start · Bloqueada por ##{blocking.number}")
      expect(added.events.map(&:kind)).to eq(%w[created blocked])
    end

    it "waits for a sentence too" do
      add("Espera los precios")

      expect(blocked_text(added)).to eq("Sin Start · Espera los precios")
    end

    it "adds nothing when the blocker is refused, and keeps what was written" do
      add("#999")

      expect(notice).to include("No hay una historia #999.")
      expect(page.at_css("[data-notice-emptied-value]")).to be_nil
      expect(added).to be_nil
    end

    it "adds nothing, and no blocker, when the story itself is refused" do
      expect { add("Espera los precios", points: nil) }.not_to change(Blocker, :count)

      expect(notice).to include("Una feature del plan necesita puntos")
      expect(added).to be_nil
    end
  end

  describe "the story that it waits for" do
    def holds(on = blocking)
      get page_of(on)
      page.css(".story-holds").find { |line| line.at_css(".label")&.text == "Bloquea" }&.at_css(".holds")&.text.to_s.squish
    end

    it "says which stories wait for it, on its page and open in its panel" do
      shop = create_project(name: "Tienda en línea")
      other = add_story(shop, "Abrir la caja")
      block("##{blocking.number}")
      block("Cafetería Nube ##{blocking.number}", waiting: other)

      expect(holds).to eq("##{story.number}, Tienda en línea ##{other.number}")
      get project_path(project, open: blocking.id)
      expect(page.at_css("#open-#{blocking.id} .holds").text.squish).to eq("##{story.number}, Tienda en línea ##{other.number}")
    end

    it "stops saying it when the blocker is removed, or either story is accepted or archived" do
      block("##{blocking.number}")
      expect(holds).to eq("##{story.number}")

      run(:Archive, story.id)
      expect(holds).to eq("")
      run(:Restore, story.id)
      take(blocking, "start", "finish", "deliver", "accept")
      expect(holds).to eq("")
      run(:Undo, blocking.events.last.id)
      expect(holds).to eq("##{story.number}")

      run(:Unblock, story.reload.standing_blockers.first.id)
      expect(holds).to eq("")
    end
  end

  it "keeps a sentence that only mentions a number" do
    block("##{blocking.number} del cliente")

    expect(blocked_text).to eq("Sin Start · ##{blocking.number} del cliente")
  end

  it "is not told as held by the story when its project is archived" do
    garden = create_project(name: "Huerto")
    run(:BlockBy, add_story(garden, "Regar").id, blocking_id: blocking.id).value!
    get page_of(blocking)
    expect(page.at_css(".story-holds").text).to include("Huerto #1")

    garden.archive
    get page_of(blocking)
    expect(page.at_css(".story-holds")).to be_nil
  end
end
