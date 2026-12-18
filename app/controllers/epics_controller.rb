# The epics of a project: their names, what they are for, and their order, which moves no story (rule 31).
class EpicsController < ApplicationController
  def create
    epic = project.epics.new(position: (project.epics.maximum(:position) || 0) + 1)
    save epic, opened: ->(saved) { saved.id.to_s }, kept: "new"
  end

  def update
    save project.epics.find(params[:id]), opened: ->(saved) { saved.id.to_s }, kept: "edit-#{params[:id]}"
  end

  # Swaps places with the epic above or below. At either end nothing moves.
  def move
    project.with_lock do
      epics = project.epics.to_a
      index = epics.index { |epic| epic.id == params[:id].to_i } or raise ActiveRecord::RecordNotFound
      neighbour = params[:direction] == "up" ? index - 1 : index + 1
      swap(epics[index], epics[neighbour]) if neighbour.between?(0, epics.size - 1)
    end
    redirect_to same_view, status: :see_other
  end

  # Puts a story of this project in the epic, found by its #N or by its whole title. The number of another project's
  # story finds nothing here. An accepted one may join, as from its own Epic line; the list only suggests open ones.
  def bring
    epic = project.epics.find(params[:id])
    text = params[:story].to_s.strip
    number = story_number(text)
    story = number ? project.stories.find_by(number:) : story_titled(epic, text)
    return refuse(Stories::Domain::Refusal.new(:story_not_in_project), words: { number: }) if number && !story
    return refuse(Stories::Domain::Refusal.new(:story_number_missing)) unless story

    answer Stories::UseCases::ChangeEpic.new.call(story.id, epic_id: epic.id, actor: Current.actor), emptied: "epic-bring-#{epic.id}"
  end

  private

  # "#12 Pagar con tarjeta", "#12" or a bare "12" name story 12. A title that starts with a number, as "3 pagos", does not.
  def story_number(text)
    (text[/\A#(\d+)\b/, 1] || text[/\A(\d+)\z/, 1])&.to_i
  end

  # A whole title, whatever its capitals, among the stories the epic can take. Two with the same title name neither.
  def story_titled(epic, text)
    found = epic.stories_to_bring.where("lower(title) = ?", text.downcase).limit(2).to_a
    found.first if found.one?
  end

  def project
    @project ||= Project.find(params[:project_id])
  end

  # A name that is refused says why, and its form stays open to try again.
  def save(epic, opened:, kept:)
    if epic.update(name: params[:name].to_s, description: params[:description].to_s)
      redirect_to same_view(add: { epic: opened.(epic) }), status: :see_other
    else
      flash[:alert] = epic.errors.full_messages.to_sentence
      redirect_to same_view(add: { epic: kept }), status: :see_other
    end
  end

  def swap(one, other)
    first, second = one.position, other.position
    first, second = one.id, other.id if first == second
    one.update_columns(position: second)
    other.update_columns(position: first)
  end
end
