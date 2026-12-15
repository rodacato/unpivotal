# What a change of the plan took to another iteration, read on the board of the moved story's own project, and kept
# small enough for the flash: the notice names a few, the rows mark a bounded number.
class WhatMoved
  TOLD = 3
  MARKED = 50

  def initialize(story, before:, board:)
    @story = story
    @before = before
    @board = board
  end

  def to_flash
    after = @board.offsets
    return if after.empty?

    others = Plan.shifted(before: @before, after:, moved: @story.id)
    numbers = Story.where(id: others.first(TOLD).map(&:first)).pluck(:id, :number).to_h
    {
      "moved" => moved(after), "more" => [ others.size - TOLD, 0 ].max, "marked" => others.first(MARKED).map(&:first),
      "told" => others.first(TOLD).map { |id, offset| [ numbers[id], iteration(offset) ] }
    }
  end

  private

  # The moved story when it changed iteration, with that iteration and whether it came from outside the plan.
  def moved(after)
    to = after[@story.id]
    return if to.nil? || @before[@story.id] == to

    { "id" => @story.id, "number" => @story.number, "iteration" => iteration(to), "entered" => !@before.key?(@story.id) }
  end

  def iteration(offset) = @board.iteration(offset).number
end
