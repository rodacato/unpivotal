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
    points = week.offset.zero? ? current_points(week, velocity) : [ "#{week.planned_points} de #{velocity} planeados" ]
    [ ("#{waiting} en curso" if waiting.positive?), *points ].compact.join(" · ")
  end

  # Current says what it holds, not its points out of the velocity: working with agents, a week can pass it many times over.
  def current_points(week, velocity)
    room = velocity - week.planned_points
    [ ("#{week.accepted_points} aceptados" if week.accepted_points.positive?), "#{week.open_points} por terminar",
      ("caben #{room} más" if room.positive?) ]
  end

  def moment(time)
    time = time.in_time_zone
    day = case Date.current - time.to_date
    when 0 then "hoy"
    when 1 then "ayer"
    when 2..6 then l(time, format: "%A %-d,")
    else l(time, format: time.year == Date.current.year ? "%-d %b," : "%-d %b %Y,")
    end
    "#{day} #{time.strftime("%H:%M")}"
  end

  def project_status(project)
    return "en pausa" if project.paused?
    return "sin historias" if project_list.empty?(project)

    count = project_list.in_progress(project)
    count.zero? ? "nada en curso" : "#{count} en curso"
  end
end
