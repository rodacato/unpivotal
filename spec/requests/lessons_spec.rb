require "rails_helper"

RSpec.describe "Lessons", type: :request do
  let(:project) { create_project }
  let(:story) { add_story(project) }

  before do
    create_owner
    log_in
  end

  def lessons
    get edit_project_path(project)
    page.css("section[aria-labelledby=lessons] li").map { |line| line.text.squish }
  end

  def write(body, **mark)
    get story_path(story)
    submit(page.at_css("#note-of-#{story.id}"), { body:, **mark })
  end

  it "are notes with a mark, listed in the settings of their project, the latest first" do
    write("Sin marca")
    write("La pasarela cobra dos veces si se reintenta.", lesson: "1")
    write("El total lleva la propina.", lesson: "1")
    run(:WriteNote, add_story(create_project(name: "Huerto")).id, body: "De otro", lesson: true)

    expect(lessons).to eq([ "##{story.number}El total lleva la propina.", "##{story.number}La pasarela cobra dos veces si se reintenta." ])
  end

  it "keep the mark that another window gave them when an old page corrects the text" do
    write("La pasarela cobra dos vezes.")
    note = story.notes.first
    get story_path(story)
    old_page = page.at_css("#note-#{note.id} form")
    run(:CorrectNote, note.id, body: note.body, was: note.body, lesson: true)
    submit(old_page, { _method: "patch", body: "La pasarela cobra dos veces.", was: note.body, was_lesson: "" })

    expect(note.reload).to have_attributes(body: "La pasarela cobra dos veces.", lesson: true)
  end

  it "keep their tick while the page refreshes" do
    write("Una nota")

    expect(page.css("input[type=checkbox][name=lesson]").map { |box| box["data-keeps-draft"] }).to eq(%w[true true])
  end

  it "stop being one when the mark is taken off, and the text stays" do
    write("La pasarela cobra dos veces.", lesson: "1")
    note = story.notes.first
    get story_path(story)
    expect(page.at_css("#note-#{note.id} .label").text).to include("Aprendizaje")
    submit(page.at_css("#note-#{note.id} form"), { _method: "patch", body: note.body, was: note.body, was_lesson: "1" })

    expect(note.reload).to have_attributes(body: "La pasarela cobra dos veces.", lesson: false)
    expect(lessons).to be_empty
  end
end
