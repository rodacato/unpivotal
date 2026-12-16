class SummariesController < ApplicationController
  def show
    @space = chosen_space
    @page = SummaryPage.new(space: @space, day: params[:day], week: params[:week], today: Date.current)
  end
end
