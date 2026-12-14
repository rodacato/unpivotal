class HomeController < ApplicationController
  def show
    @space = Space.find_by(id: params[:espacio])
    @my_work = MyWork.new(space: @space, today: Date.current)
    @state = BoardState.from(params)
  end
end
