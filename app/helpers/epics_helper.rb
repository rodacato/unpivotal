module EpicsHelper
  def epic_pace(summary)
    pace_bar({ accepted: summary.accepted, in_progress: summary.in_progress, planned: summary.planned })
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
