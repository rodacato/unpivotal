class HomeController < ApplicationController
  def show
    @my_work = MyWork.new(space: Space.find_by(id: params[:espacio]), today: Date.current)
    @state = BoardState.from(params)
  end
end
