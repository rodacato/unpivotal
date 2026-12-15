# The second view of My work: the plan of each project of a space, or of all, side by side.
class SideBySidesController < ApplicationController
  def show
    @space = chosen_space
    @my_work = MyWork.new(space: @space, today: Date.current)
    @state = BoardState.from(params)
  end
end
