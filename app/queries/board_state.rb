# What the owner has open on the project screen. It lives in the address, so a reload keeps it.
BoardState = Data.define(:open, :adding, :accepted_shown, :rejecting, :choosing_points, :correcting, :searching, :focus, :epic, :opened) do
  def self.from(params)
    new(
      open: params[:open].to_s.split(",").map(&:to_i),
      adding: params[:adding].presence_in(Stories::Domain::Facts::LISTS),
      accepted_shown: params[:accepted_shown] == "1",
      rejecting: params[:rejecting].to_i,
      choosing_points: params[:choosing_points].to_i,
      correcting: params[:correcting].to_s[/\A(?:\d+-\d+|task-\d+-\h{12})\z/],
      searching: params[:searching] == "1",
      focus: params[:focus].presence_in(Project::PANELS),
      epic: params[:epic].to_s[/\A(?:new|(?:edit-)?\d+)\z/],
      opened: params[:opened].presence_in(Project::PANELS)
    )
  end

  def open?(story)
    open.include?(story.id) || rejecting?(story) || choosing_points?(story)
  end

  def rejecting?(story)
    rejecting == story.id && story.state == "delivered"
  end

  def choosing_points?(story)
    choosing_points == story.id && !story.feature?
  end

  # Names the text that a correction started from. After a conflict it keeps the old name, so the page
  # keeps what the owner wrote.
  def version_of(note)
    version(note.id.to_s, note.updated_at.strftime("%s%6N"))
  end

  # The same for a task, whose id may also be that of a note. It comes from its text, so ticking it keeps a correction open.
  def task_version_of(task)
    version("task-#{task.id}", Digest::SHA256.hexdigest(task.body).first(12))
  end

  # The panels in view, from those that the project keeps open. Three fit: a panel just opened, or a search, takes the place
  # of the last one, which comes back on closing it. Never that of Current, nor of the one where a story is being added.
  def panels(open_panels)
    shown = Project::PANELS & [ *open_panels, adding ]
    shown = in_view_with_opened(shown) if shown.include?(opened) && shown.size > 3
    return shown unless searching && shown.size > 2

    shown - [ (shown - [ "current", adding ]).last ]
  end

  # Those that a narrow window can show: the panels in view, and the one chosen in its rail even if a wide window
  # keeps it closed. That one is drawn for the narrow window only.
  def narrow_panels(open_panels)
    Project::PANELS & [ *panels(open_panels), focus ]
  end

  # The one panel that a narrow window shows. A story being added, until the rail chooses another; then a search, then
  # the one chosen in the rail, then the first.
  def focused(panels, search:)
    return adding if adding && [ nil, adding ].include?(focus)
    return "search" if search

    focus.presence_in(panels) || panels.first
  end

  def toggle(story)
    return with(open: open + [ story.id ]) unless open?(story)

    with(open: open - [ story.id ], rejecting: 0, choosing_points: 0)
  end

  def to_params
    { open: open.join(",").presence, adding:, accepted_shown: ("1" if accepted_shown), searching: ("1" if searching), focus:, epic:, opened: }.compact
  end

  private

  # The board scrolls sideways past three, so the one just opened would land out of view.
  def in_view_with_opened(shown)
    staying = shown & [ "current", adding, opened ]
    Project::PANELS & [ *staying, *(shown - staying).first(3 - staying.size) ]
  end

  def version(name, mark)
    return correcting if correcting&.start_with?("#{name}-")

    "#{name}-#{mark}"
  end
end
