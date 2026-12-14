class SummariesController < ApplicationController
  def show
    @space = Space.find_by(id: params[:espacio])
    @page = SummaryPage.new(space: @space, day: params[:dia], week: params[:semana], today: Date.current)
  end
end
