module StoriesHelper
  TYPES = %w[feature bug chore release].freeze
  # One bar per step of the scale, so 5 and 8 are told apart at a glance.
  POINT_BARS = { 1 => 1, 2 => 2, 3 => 3, 5 => 4, 8 => 5 }.freeze

  # An estimate off the scale, as an import or a console may leave, draws the bars of the step below it. A 0, which was
  # on the scale once, has none.
  def point_bars(points)
    POINT_BARS.select { |step, _| step <= points }.values.last || 0
  end

  # A type that the app no longer has, as an old event may hold, is said as it was saved.
  def type_name(type)
    TYPES.include?(type) ? t("story_types.#{type}") : type
  end

  def type_options
    TYPES.map { |type| [ type_name(type), type ] }
  end

  # The icon of a type with its name on hover: a ★ alone reads as a favourite. The name is a title of its place, so a
  # row's text stays its own.
  def type_icon(type)
    tag.span(icon(type, size: 16, label: type_name(type)), class: "row-kind", title: type_name(type))
  end

  # An SVG, because the content security policy refuses the inline style that would place each bar.
  def points_glyph(points)
    tag.svg(viewBox: "0 0 9 14", width: 9, height: 14, class: "points-glyph", "aria-hidden": true) do
      safe_join(Array.new(point_bars(points)) { |bar| tag.rect(x: 0, y: 12.5 - (bar * 3), width: 9, height: 1.5) })
    end
  end

  # Only a feature is estimated, so a bug or a chore leaves the column empty and the columns stay aligned.
  def row_points(type, estimate)
    return tag.span(class: "row-points") unless type == "feature" && estimate

    tag.span(points_glyph(estimate), class: "row-points", role: "img", "aria-label": points_count(estimate), title: points_count(estimate))
  end

  def story_number(number)
    tag.span("##{number}", class: "number")
  end

  # The #N of an open story, which copies the address of its page. Boxed, it starts the tool line with the link icon.
  def copied_number(record, boxed: false)
    text = boxed ? safe_join([ tag.span(icon("link", size: 13), class: "number-link"), tag.span("##{record.number}", class: "number-text") ]) : "##{record.number}"
    tag.button(text, type: "button", class: token_list("number number-copy", "number-boxed": boxed), "aria-label": t("stories.copied_number.copy", number: record.number),
               data: { controller: "copy-link", action: "copy-link#copy", copy_link_path_value: story_page_path(record), tip: t("stories.copied_number.tip"),
                       copy_link_copied_value: t("stories.copied_number.copied", number: record.number), copy_link_by_hand_value: t("stories.copied_number.by_hand") })
  end

  # When the story last changed and who changed it, from its newest event.
  def last_change(record)
    event = record.events.reorder(id: :desc).first or return
    t("stories.last_change.text", at: l(event.created_at.in_time_zone, format: "%-d %b, %H:%M"), by: changed_by(Actor.of(event)))
  end

  def changed_by(actor)
    return t("stories.last_change.owner") if actor.owner?
    return t("stories.last_change.project_move") if actor == Actor::PROJECT_MOVE

    actor.agent? ? agent_name(actor) : t("stories.last_change.import")
  end

  # The step that an open story offers to undo. The Accept of a closed week stays, so it is not offered.
  def step_to_undo(story, record)
    return if Stories::Domain::Rules.accept_closed?(story, today: Date.current)

    event = record.change_to_undo
    event if event && Stories::Domain::Rules::STEPS.include?(event.kind)
  end

  # Named as the button that did it. The Finish of the owner accepts a chore, and one from an agent waits for the Accept.
  def step_name(event, story)
    return "Finish" if story.type == "chore" && event.data.dig("before", "state") == "started"

    { "started" => "Start", "finished" => "Finish", "delivered" => "Deliver", "accepted" => "Accept", "rejected" => "Reject" }.fetch(event.kind)
  end

  def board_path(state, **changes)
    here_path(state.with(**changes))
  end

  # The same screen, project or My work, with that open. also has what a state does not keep.
  def here_path(state, also: {})
    open = state.to_params.merge(also)
    return project_path(@project, open) if @project

    space = { space_id: @space&.id }.compact.merge(open)
    controller_name == "side_by_sides" ? side_by_side_path(space) : root_path(space)
  end

  # The story whose Finish is asking about its open tasks. Every screen with a Finish can ask, the search too.
  def story_finishing
    return @story_finishing if defined?(@story_finishing)

    story = Story.kept.find_by(id: params[:finishing].to_i, state: "started") if params[:finishing]
    @story_finishing = story if story&.tasks&.reject(&:done)&.any?
  end

  # The same screen with the question of Finish answered.
  def without_finishing_path
    [ request.path, request.query_parameters.except("finishing").to_query.presence ].compact.join("?")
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

  # A row says its state in words only when no button says it: Finish already tells that a story is Started.
  def state_in_words?(story)
    !story.unstarted? && Stories::Domain::Rules.next_steps(story).empty?
  end

  # Rule 20: a blocked story offers no Start, so it says why its button is missing. Once started, the blocker only warns.
  # An idea of the Icebox has no Start either way, so it says nothing.
  def blocked_from_start?(story)
    story.blocked && story.unstarted? && !story.icebox? && !story.release? && !story.archived
  end

  def row_tone(story)
    return "row-accepted" if story.accepted?
    return "row-in-progress" if story.in_progress?

    story.icebox? ? "row-icebox" : "row-planned"
  end

  # Why the iterations above this one are not shown: no story ends in them, and these points fill them.
  def gap_text(gap)
    numbers = gap.offsets.map { |offset| @board.iteration(offset).number }
    sources = [ (t("plan_gap.current") if gap.current), *gap.stories.map { |story| "##{@board.record(story).number}" } ].compact
    t("plan_gap.text", iterations: t("plan_gap.iterations", count: numbers.size, numbers: in_words(numbers)),
                       sources: in_words(sources.map { |source| t("plan_gap.from", source:) }))
  end

  def in_words(items)
    items.to_sentence
  end

  # One continuous bar, its length the velocity or what the week holds if more: accepted, in progress, planned, then room.
  # An SVG, because the content security policy refuses the inline style that would give each part its width.
  def pace(week, velocity)
    points_by_state = %i[accepted in_progress planned].to_h { |state| [ state, week.bars.select { |bar| bar.state == state }.sum(&:points) ] }
    pace_bar(points_by_state, room: velocity)
  end

  # The same bar for a week or an epic, from its points by state; an epic has no room to show.
  def pace_bar(points_by_state, room: 0)
    points = points_by_state.values.sum
    width = [ points, room ].max
    return if width.zero?

    tag.svg(viewBox: "0 0 #{width} 1", preserveAspectRatio: "none", class: "pace-bar") do
      safe_join([ (pace_room(width) if room > points), *pace_parts(points_by_state) ])
    end
  end

  # Drawn under the parts across the whole width, so only its outline beyond them shows.
  def pace_room(width)
    tag.rect(x: 0, y: 0, width:, height: 1, class: "pace-room")
  end

  def pace_parts(points_by_state)
    start = 0
    points_by_state.reject { |_, points| points.zero? }.map do |state, points|
      part = tag.rect(x: start, y: 0, width: points, height: 1, class: "pace-#{state.to_s.dasherize}")
      start += points
      part
    end
  end

  def event_text(event)
    after = event.data.fetch("after", {})
    # Until December 2026, choosing the same points or type was told as a change.
    return t("history.same") if after.empty? && %w[estimated type_changed].include?(event.kind)

    case event.kind
    when "created" then t("history.created.#{after["list"]}")
    when "moved" then move_text(after)
    when "changed_project" then t("history.changed_project", **project_change(event))
    when "blocked", "unblocked" then blocker_text(event)
    when "estimated" then t("history.estimated", count: after["estimate"])
    when "type_changed" then t("history.type_changed", type: type_name(after["type"]))
    when "rejected" then t("history.rejected", reason: after["rejection_reason"])
    when "dated" then after["release_on"] ? t("history.dated", day: l(Date.iso8601(after["release_on"]), format: "%-d %b %Y")) : t("history.undated")
    when "pull_request_linked" then after["pull_request"] ? t("history.pull_request_linked", link: pull_request_name(after["pull_request"])) : t("history.pull_request_removed")
    when "edited" then t("history.#{event.data["restored"] ? "text_restored" : "edited"}.#{event.data["field"]}")
    when "tasks_added" then t("history.tasks_added", count: event.data["task_ids"].size)
    when "task_done", "task_reopened", "task_corrected", "task_removed" then t("history.#{event.kind}", task: task_words(event))
    when "label_added", "label_removed" then t("history.#{event.kind}", label: event.data["name"])
    when "image_added", "image_removed" then t("history.#{event.kind}", image: event.data["filename"])
    when "epic_changed" then epic_text("history", after)
    else t("history.#{event.kind}")
    end
  end

  # «PR #49» for a pull request or merge request, otherwise the address without its scheme.
  def pull_request_name(url)
    number = url[%r{/(?:pull|pulls|merge_requests)/(\d+)}, 1]
    number ? t("stories.pull_request.short", number:) : url.delete_prefix("https://").delete_prefix("http://").truncate(40)
  end

  # The text that the task has now. One that was removed is read from the event that removed it.
  def task_words(event)
    task_id = event.data["task_id"]
    Task.find_by(id: task_id)&.body ||
      Event.where(story_id: event.story_id, kind: "task_removed").find_by("data @> ?", { task_id: }.to_json).data["body"]
  end

  # The project it went to, and the number it had in the one it left, by the names they have now.
  def project_change(event)
    names = Project.where(id: event.data["project"].values).pluck(:id, :name).to_h
    names.default = t("history.purged_project")
    { project: names[event.data.dig("project", "after")], was: "#{names[event.data.dig("project", "before")]} ##{event.data.dig("number", "before")}" }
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

  # How a row says that the last change of the plan took it to another week: the story moved, or one that it pushed.
  def shift_mark(story)
    shifted = flash[:shifted] or return
    return t("shifts.just_moved") if shifted.dig("moved", "id") == story.id

    t("shifts.moved_here") if shifted["marked"].include?(story.id)
  end

  # What the notice adds after a change of the plan: the iteration of the moved story, unless the notice already says
  # that it changed list, and which others changed iteration. Nil when no story changed iteration.
  def shift_text(shifted, event)
    moved = shifted["moved"]
    list_told = event.kind == "moved" && event.data.dig("after", "list")
    told = [ (moved_text(moved) if moved && !list_told),
             *shifted["told"].map { |number, iteration| t("shifts.other", number:, iteration:) },
             (t("shifts.more", count: shifted["more"]) if shifted["more"].positive?) ].compact
    told.join(" ").presence
  end

  def moved_text(moved)
    number, iteration = moved.values_at("number", "iteration")
    moved["entered"] ? t("shifts.entered", number:, iteration:) : t("shifts.moved", number:, iteration:)
  end

  # What just happened, with the number first as everywhere else.
  def done_text(event)
    after = event.data.fetch("after", {})
    key = event.kind == "moved" ? [ "moved", ("stopped" if after["state"]), after["list"] || "place" ].compact.join(".") : event.kind
    key = "created.#{after["list"]}" if event.kind == "created"
    key = "undated" if event.kind == "dated" && after["release_on"].nil?
    key = "pull_request_removed" if event.kind == "pull_request_linked" && after["pull_request"].nil?
    words = event.kind == "changed_project" ? project_change(event) : {}
    text = event.kind == "epic_changed" ? epic_text("done", after) : t("done.#{key}", count: after["estimate"].to_i, type: type_name(after["type"]), **words)
    safe_join([ story_number(event.story.number), " ", text ])
  end

  # The epic by the name it has now. One that is gone reads as none.
  def epic_text(where, after)
    epic = Epic.find_by(id: after["epic_id"])
    epic ? t("#{where}.epic_changed.in", epic: epic.name) : t("#{where}.epic_changed.out")
  end
end
