# What is written in the project menu travels in the body, as in a search, so no address or log has it.
class FindersController < ApplicationController
  def create
    @found = QuickSearch.new(params[:text], here: params[:here])
    render layout: false
  end
end
