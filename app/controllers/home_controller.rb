class HomeController < ApplicationController
  def show
    @space = chosen_space
    @my_work = MyWork.new(space: @space, today: Date.current)
    @state = BoardState.from(params)
  end
end
