module SummariesHelper
  def period_path(period)
    key = period.day? ? :day : :week
    summary_path({ space_id: @space&.id, key => period.starts_on.iso8601 }.compact)
  end

  def period_title(period, today)
    period.day? ? day_title(period, today) : week_title(period, today)
  end

  def day_title(period, today)
    recent = recent_day(period, today)
    recent ? t("summaries.period.#{recent}") : l(period.starts_on, format: "%A").capitalize
  end

  def week_title(period, today)
    week = { 0 => "this_week", 7 => "last_week" }.fetch((Iteration.monday_of(today) - period.starts_on).to_i, "week")
    t("summaries.period.#{week}")
  end

  # Today and yesterday are named, any other day by its weekday.
  def recent_day(period, today)
    { 0 => "today", 1 => "yesterday" }[(today - period.starts_on).to_i]
  end

  # Completes the title, which already has the weekday of any day before yesterday.
  def period_dates(period, today)
    return week_dates(period) unless period.day?

    l(period.starts_on, format: today - period.starts_on > 1 ? "%-d %b" : "%A %-d %b")
  end

  # "Ayer, sábado 12", as the list of days names them.
  def day_name(period, today)
    weekday = l(period.starts_on, format: "%A %-d")
    recent_day(period, today) ? "#{period_title(period, today)}, #{weekday}" : weekday.capitalize
  end

  def day_count(summary)
    counts = [ (t("summaries.counts.accepted", count: summary.accepted.size) if summary.accepted.any?),
               (t("summaries.counts.progressed", count: summary.progressed.size) if summary.progressed.any?),
               (t("summaries.counts.newly_blocked", count: summary.newly_blocked.size) if summary.newly_blocked.any?) ].compact
    counts.any? ? counts.join(" · ") : t("summaries.counts.no_changes")
  end

  def points_count(points)
    t("points", count: points)
  end

  def accepted_count(stories)
    "#{t("summaries.counts.accepted", count: stories.size)} · #{points_count(stories.sum { |story| story.estimate.to_i })}"
  end

  def since(date, today)
    t("summaries.since", day: l(date, format: today - date < 7 ? "%A" : "%-d %b"))
  end

  def steps_text(steps)
    steps.map { |step| t("summary.steps.#{step}") }.join(" · ")
  end

  def notes_text(page, story)
    page.notes_of(story).map { |note| "  #{note.created_at.strftime("%H:%M")} #{note.body.gsub("\n", "\n  ")}" }
  end

  # The same summary as plain text, to paste it anywhere.
  def summary_text(page)
    lines = [ "#{period_title(page.period, page.today)} · #{period_dates(page.period, page.today)} · #{page.space&.name || t("summaries.show.all_spaces")}" ]
    lines << "" << t("summaries.text.accepted", stories: accepted_count(page.accepted)) if page.accepted.any?
    page.accepted.each { |story| lines.push("- ##{story.number} #{story.title} (#{story.project.name})", *notes_text(page, story)) }
    lines << "" << t("summaries.text.progressed", count: page.progressed.size) if page.progressed.any?
    page.progressed.each do |entry|
      lines.push("- ##{entry.story.number} #{entry.story.title} (#{entry.story.project.name}): #{steps_text(entry.steps)}", *notes_text(page, entry.story))
    end
    lines << "" << t("summaries.text.still_blocked", count: page.blocked.size) if page.blocked.any?
    lines += page.blocked.map { |story, from| "- ##{story.number} #{story.title} (#{story.project.name}): #{page.reasons_of(story)}, #{since(from, page.today)}" }
    lines << "" << t("summaries.text.no_changes") if page.empty?
    lines.join("\n")
  end
end
