# What the owner has open on the project screen. It lives in the address, so a reload keeps it.
BoardState = Data.define(:open, :adding, :accepted_shown, :rejecting, :choosing_points, :correcting, :searching) do
  def self.from(params)
    new(
      open: params[:abiertas].to_s.split(",").map(&:to_i),
      adding: params[:agregar].presence_in(Stories::Domain::Facts::LISTS),
      accepted_shown: params[:aceptadas] == "1",
      rejecting: params[:rechazar].to_i,
      choosing_points: params[:puntos].to_i,
      correcting: params[:nota].to_s[/\A\d+-\d+\z/],
      searching: params[:buscar] == "1"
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
    return correcting if correcting&.start_with?("#{note.id}-")

    "#{note.id}-#{note.updated_at.strftime("%s%6N")}"
  end

  # The panels in view, from those that the project keeps open. With three, a search takes the place of the last one, which
  # comes back on closing it. Never that of Current, nor of the one where a story is being added.
  def panels(open_panels)
    shown = Project::PANELS & [ *open_panels, adding ]
    return shown unless searching && shown.size > 2

    shown - [ (shown - [ "current", adding ]).last ]
  end

  def toggle(story)
    return with(open: open + [ story.id ]) unless open?(story)

    with(open: open - [ story.id ], rejecting: 0, choosing_points: 0)
  end

  def to_params
    { abiertas: open.join(",").presence, agregar: adding, aceptadas: ("1" if accepted_shown), buscar: ("1" if searching) }.compact
  end
end
