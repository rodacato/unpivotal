module StoriesHelper
  TYPE_NAMES = { "feature" => "Feature", "bug" => "Bug", "chore" => "Chore", "release" => "Entrega" }.freeze
  TYPE_OPTIONS = TYPE_NAMES.invert.to_a.freeze

  def story_number(number)
    tag.span("##{number}", class: "number")
  end

  def board_path(state, **changes)
    here_path(state.with(**changes))
  end

  # The same screen, project or My work, with that open. also has what a state does not keep.
  def here_path(state, also: {})
    open = state.to_params.merge(also)
    return project_path(@project, open) if @project

    space = { espacio: @space&.id }.compact.merge(open)
    controller_name == "side_by_sides" ? side_by_side_path(space) : root_path(space)
  end

  # A button that changes a story and stays on the same screen, with what is written in other forms.
  def story_button(text, path, story:, **options)
    button_to text, path, method: :patch, form: { data: { turbo_action: "replace", changes_story: story } }, **options
  end

  # Where the strip of this screen says that the owner left off, so its note says the same.
  def left_off
    return @left_off if defined?(@left_off)

    @left_off = @my_work ? @my_work.left_off : Journal::Queries::WhereILeftOff.call(project_id: @project.id)
  end

  def row_tone(story)
    return "row-accepted" if story.accepted?
    return "row-in-progress" if story.in_progress?

    story.icebox? ? "row-icebox" : "row-planned"
  end

  # One segment per point, grouped by story. Empty ones are room left in the week.
  def pace(week, velocity)
    bars = week.bars.map { |bar| [ bar.state, bar.points ] }
    room = velocity - week.planned_points
    bars << [ :room, room ] if room.positive?

    safe_join(bars.flat_map do |state, points|
      Array.new(points) { |index| tag.span(class: [ "pace-#{state.to_s.dasherize}", ("pace-last" if index == points - 1) ]) }
    end)
  end

  def event_text(event)
    after = event.data.fetch("after", {})
    # Until December 2026, choosing the same points or type was told as a change.
    return t("history.same") if after.empty? && %w[estimated type_changed].include?(event.kind)

    case event.kind
    when "created" then t("history.created.#{after["list"]}")
    when "moved" then move_text(after)
    when "blocked", "unblocked" then blocker_text(event)
    when "estimated" then t("history.estimated", count: after["estimate"])
    when "type_changed" then t("history.type_changed", type: TYPE_NAMES.fetch(after["type"], after["type"]))
    when "rejected" then t("history.rejected", reason: after["rejection_reason"])
    when "dated" then after["release_on"] ? t("history.dated", day: l(Date.iso8601(after["release_on"]), format: "%-d %b %Y")) : t("history.undated")
    when "edited" then t("history.edited.#{event.data["field"]}")
    else t("history.#{event.kind}")
    end
  end

  def blocker_text(event)
    blocker = Blocker.find(event.data["blocker_id"])
    words = blocker.words(event.project_id)
    blocker.blocking_story ? t("history.#{event.kind}_by", story: words) : t("history.#{event.kind}", reason: words)
  end

  def move_text(after)
    move = t("history.moved.#{after["list"] || "place"}")
    return t("history.moved.stopped", move:) if after["state"]

    after["estimate"] ? t("history.moved.with_points", move:, count: after["estimate"]) : move
  end

  SHIFTS_TOLD = 3

  # How a row says that the last change of the plan took it to another week: the story moved, or one that it pushed.
  def shift_mark(story)
    shifted = flash[:shifted] or return
    moved, from, to = shifted["moved"]
    return "Recién movida" if moved == story.id && !to.nil? && from != to

    "Pasó a esta semana" if shifted["others"].any? { |id, _| id == story.id }
  end

  # What the notice adds after a change of the plan: the iteration of the moved story, unless the notice already says
  # that it changed list, and which others changed iteration. Nil when no story changed iteration.
  def shift_text(shifted, board, event)
    moved, from, to = shifted["moved"]
    others = shifted["others"]
    numbers = Story.where(id: [ moved, *others.map(&:first) ]).pluck(:id, :number).to_h
    list_told = event.kind == "moved" && event.data.dig("after", "list")
    told = [ (moved_text(numbers[moved], from, board.iteration(to).number) if to && from != to && !list_told),
             *others.first(SHIFTS_TOLD).map { |id, offset| "##{numbers[id]} pasó a la #{board.iteration(offset).number}." },
             ("Y #{others.size - SHIFTS_TOLD} más cambiaron de iteración." if others.size > SHIFTS_TOLD) ].compact
    told.join(" ").presence
  end

  def moved_text(number, from, iteration)
    "##{number} #{from.nil? ? "entró a" : "pasó a"} la iteración #{iteration}."
  end

  # What just happened, with the number first as everywhere else.
  def done_text(event)
    after = event.data.fetch("after", {})
    key = event.kind == "moved" ? [ "moved", ("stopped" if after["state"]), after["list"] || "place" ].compact.join(".") : event.kind
    key = "created.#{after["list"]}" if event.kind == "created"
    text = t("done.#{key}", count: after["estimate"].to_i, type: TYPE_NAMES[after["type"]])
    safe_join([ story_number(event.story.number), " ", text ])
  end
end
