class SummariesController < ApplicationController
  def show
    @space = chosen_space
    @page = SummaryPage.new(space: @space, day: params[:dia], week: params[:semana], today: Date.current)
  end
end
