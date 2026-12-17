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

  private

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
