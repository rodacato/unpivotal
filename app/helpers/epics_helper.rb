module EpicsHelper
  # One mark per point, as the pace of a week: accepted, in progress, then planned.
  def epic_pace(summary)
    bars = { accepted: summary.accepted, in_progress: summary.in_progress, planned: summary.planned }
    safe_join(bars.flat_map do |state, points|
      Array.new(points) { |index| tag.span(class: [ "pace-#{state.to_s.dasherize}", ("pace-last" if index == points - 1) ]) }
    end)
  end

  # "8 de 13 puntos aceptados · 1 bloqueada · 1 idea en el Icebox", saying only what is there.
  def epic_facts(summary)
    [
      t("epics.facts.accepted", accepted: summary.accepted, count: summary.total),
      (t("epics.facts.blocked", count: summary.blocked) if summary.blocked.positive?),
      (t("epics.facts.ideas", count: summary.ideas) if summary.ideas.positive?)
    ].compact.join(" · ")
  end
end
