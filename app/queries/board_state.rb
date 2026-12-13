# What the owner has open on the project screen. It lives in the address, so a reload keeps it.
BoardState = Data.define(:open, :adding, :accepted_shown, :rejecting, :choosing_points) do
  def self.from(params)
    new(
      open: params[:abiertas].to_s.split(",").map(&:to_i),
      adding: params[:agregar].presence_in(Project::PANELS),
      accepted_shown: params[:aceptadas] == "1",
      rejecting: params[:rechazar].to_i,
      choosing_points: params[:puntos].to_i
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

  def toggle(story)
    return with(open: open + [ story.id ]) unless open?(story)

    with(open: open - [ story.id ], rejecting: 0, choosing_points: 0)
  end

  def to_params
    { abiertas: open.join(",").presence, agregar: adding, aceptadas: ("1" if accepted_shown) }.compact
  end
end
