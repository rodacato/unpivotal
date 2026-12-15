module SummariesHelper
  def period_path(period)
    key = period.day? ? :dia : :semana
    summary_path({ espacio: @space&.id, key => period.starts_on.iso8601 }.compact)
  end

  def period_title(period, today)
    return { 0 => "Hoy", 1 => "Ayer" }.fetch((today - period.starts_on).to_i) { l(period.starts_on, format: "%A").capitalize } if period.day?

    { 0 => "Esta semana", 7 => "Semana pasada" }.fetch((Iteration.monday_of(today) - period.starts_on).to_i, "Semana")
  end

  # Completes the title, which already has the weekday of any day before yesterday.
  def period_dates(period, today)
    return week_dates(period) unless period.day?

    l(period.starts_on, format: today - period.starts_on > 1 ? "%-d %b" : "%A %-d %b")
  end

  # "Ayer, sábado 12", as the list of days names them.
  def day_name(period, today)
    weekday = l(period.starts_on, format: "%A %-d")
    title = period_title(period, today)
    %w[Hoy Ayer].include?(title) ? "#{title}, #{weekday}" : weekday.capitalize
  end

  def day_count(summary)
    counts = [ (pluralize(summary.accepted.size, "aceptada", plural: "aceptadas") if summary.accepted.any?),
               ("#{summary.progressed.size} con avance" if summary.progressed.any?),
               (pluralize(summary.newly_blocked.size, "bloqueada", plural: "bloqueadas") if summary.newly_blocked.any?) ].compact
    counts.any? ? counts.join(" · ") : "sin cambios"
  end

  def points_count(points)
    pluralize(points, "punto", plural: "puntos")
  end

  def accepted_count(stories)
    "#{pluralize(stories.size, "aceptada", plural: "aceptadas")} · #{points_count(stories.sum { |story| story.estimate.to_i })}"
  end

  def since(date, today)
    "desde el #{l(date, format: today - date < 7 ? "%A" : "%-d %b")}"
  end

  def steps_text(steps)
    steps.map { |step| t("summary.steps.#{step}") }.join(" · ")
  end

  def notes_text(page, story)
    page.notes_of(story).map { |note| "  #{note.created_at.strftime("%H:%M")} #{note.body.gsub("\n", "\n  ")}" }
  end

  # The same summary as plain text, to paste it anywhere.
  def summary_text(page)
    lines = [ "#{period_title(page.period, page.today)} · #{period_dates(page.period, page.today)} · #{page.space&.name || "Todos los espacios"}" ]
    lines << "" << "Accepted: #{accepted_count(page.accepted)}" if page.accepted.any?
    page.accepted.each { |story| lines.push("- ##{story.number} #{story.title} (#{story.project.name})", *notes_text(page, story)) }
    lines << "" << "Con avance: #{page.progressed.size}" if page.progressed.any?
    page.progressed.each do |entry|
      lines.push("- ##{entry.story.number} #{entry.story.title} (#{entry.story.project.name}): #{steps_text(entry.steps)}", *notes_text(page, entry.story))
    end
    lines << "" << "Sigue bloqueado: #{page.blocked.size}" if page.blocked.any?
    lines += page.blocked.map { |story, from| "- ##{story.number} #{story.title} (#{story.project.name}): #{page.reasons_of(story)}, #{since(from, page.today)}" }
    lines << "" << "Sin cambios." if page.empty?
    lines.join("\n")
  end
end
