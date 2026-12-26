module ApplicationHelper
  # A drawing from layouts/_icons. Without a label it is decoration, and screen readers skip it.
  def icon(name, size: 16, label: nil)
    meaning = label ? { role: "img", "aria-label": label } : { "aria-hidden": true }
    tag.svg(tag.use(href: "#icon-#{name}"), width: size, height: size, class: "icon", **meaning)
  end

  # A box of fixed size above an empty panel's sentence: its drawing goes here later, without moving the text.
  def empty_drawing(panel)
    tag.div(safe_join(Array.new(3) { tag.span }), class: "empty-drawing", data: { drawing: panel }, "aria-hidden": true)
  end

  # The address of a story's page: its project and the number it shows there (ADR 0006).
  def story_page_path(story, **options)
    project_story_page_path(story.project_id, story.number, **options)
  end

  def on_board?
    controller_name == "projects" && action_name == "show"
  end

  def in_my_work?
    %w[home side_by_sides summaries cycles settings spaces agents agent_tokens searches].include?(controller_name)
  end

  # A space or an agent that could not be saved is drawn from its own address.
  def in_settings?
    %w[settings spaces agents agent_tokens].include?(controller_name)
  end

  # The same view for another space. Where there is nothing to narrow, it goes to what needs the owner.
  def in_space_path(space)
    options = { space_id: space&.id }
    case controller_name
    when "summaries" then summary_path(options.merge(day: params[:day], week: params[:week]).compact)
    when "searches" then search_path(options.compact)
    when "side_by_sides" then side_by_side_path(options.compact)
    when "cycles" then cycle_path(options.compact)
    else root_path(options.compact)
    end
  end

  def week_dates(iteration)
    first, last = iteration.starts_on, iteration.ends_on
    first_day = first.month == last.month ? first.day.to_s : l(first, format: "%-d %b")
    "#{first_day}–#{l last, format: "%-d %b"}"
  end

  def week_points(week, velocity)
    waiting = week.in_progress_without_points
    points = week.offset.zero? ? current_points(week, velocity) : [ t("week_points.planned", points: week.planned_points, velocity:) ]
    [ (t("week_points.in_progress", stories: waiting) if waiting.positive?), *points ].compact.join(" · ")
  end

  # Current says what it holds, not its points out of the velocity: working with agents, a week can pass it many times over.
  def current_points(week, velocity)
    room = velocity - week.planned_points
    [ (t("week_points.accepted", count: week.accepted_points) if week.accepted_points.positive?),
      t("week_points.open", points: week.open_points), (t("week_points.room", count: room) if room.positive?) ]
  end

  # The texts that scripts show, in the language of the page. Each key is named here so that i18n-tasks sees it used.
  def browser_texts
    {
      failed_save: t("browser.failed_save"), not_done: t("browser.not_done"), leaving: t("browser.leaving"),
      retry: t("browser.retry"), close_notice: t("browser.close_notice"), saving: t("browser.saving"),
      saved: t("browser.saved"), not_saved: t("browser.not_saved"), session_ended: t("browser.session_ended"),
      too_large: t("browser.too_large"), image_too_big: t("browser.image_too_big"), copied: t("browser.copied"),
      copy_from_here: t("browser.copy_from_here"), unsaved_text: t("browser.unsaved_text"),
      unsaved_note: t("browser.unsaved_note"), unsaved_block: t("browser.unsaved_block"),
      unsaved_tasks: t("browser.unsaved_tasks"), taken: t("browser.taken"), how_many_points: t("browser.how_many_points"),
      changes_waiting: t("browser.changes_waiting"), see_now: t("browser.see_now"),
      stale: t("browser.stale"), stale_session: t("browser.stale_session")
    }
  end

  def moment(time)
    time = time.in_time_zone
    day = case Date.current - time.to_date
    when 0 then t("moment.today")
    when 1 then t("moment.yesterday")
    when 2..6 then l(time, format: "%A %-d,")
    else l(time, format: time.year == Date.current.year ? "%-d %b," : "%-d %b %Y,")
    end
    "#{day} #{time.strftime("%H:%M")}"
  end

  def project_status(project)
    return t("project_status.paused") if project.paused?
    return t("project_status.no_stories") if project_list.empty?(project)

    in_progress_words(project_list.in_progress(project))
  end

  def space_status(space) = in_progress_words(project_list.in_progress_in(space))

  # The space of the project in view, or the one chosen in My work. Nil is all of them.
  def space_here
    @project&.persisted? ? @project.space : @space
  end

  private

  def in_progress_words(count)
    count.zero? ? t("project_status.nothing_in_progress") : t("project_status.in_progress", count:)
  end
end
