# What the summary shows: a day or a week, with its stories, and the other days and weeks to choose from.
class SummaryPage
  Period = Journal::Domain::Period
  Entry = Data.define(:story, :steps)
  FIRST_DAY = Date.new(2000)

  attr_reader :space, :period, :today

  # Opens on the last day with something done before today. A date that is not one, or that has not come, is ignored.
  def initialize(space:, day:, week:, today:)
    @space = space
    @today = today
    @done = Journal::Queries::DoneIn.new(space:)
    day, week = [ day, week ].map { |text| date_from(text) }
    @period = if week then Period.week(week)
    else Period.day(day || @done.last_day_before(today) || today)
    end
  end

  def accepted
    @accepted ||= summary.accepted.map { |id| stories.fetch(id) }
  end

  def accepted_by_project
    accepted.group_by(&:project).sort_by { |project, _| project.name.downcase }
  end

  def progressed
    @progressed ||= summary.progressed.map { |id, steps| Entry.new(story: stories.fetch(id), steps:) }
  end

  # The notes of that day, the first one first. A week leaves them to its days.
  def notes_of(story)
    return [] unless period.day?

    @notes ||= Note.where(story_id: stories.keys, created_at: period.starts_on.in_time_zone.all_day).order(:created_at, :id).group_by(&:story_id)
    @notes.fetch(story.id, [])
  end

  def author_of(note)
    @authors ||= Journal::Queries::NoteAuthors.of(stories.keys)
    @authors[note.id]&.wrote
  end

  # The agents that worked on a story in the period.
  def agents_of(story)
    summary.agents.fetch(story.id, [])
  end

  # Each story with the day since when it waits.
  def blocked
    summary.blocked.sort_by { |id, from| [ from, id ] }.map { |id, from| [ stories.fetch(id), from ] }
  end

  # What a story was waiting for at the end of the period, also if it no longer does.
  def reasons_of(story)
    @reasons ||= begin
      ends = (period.ends_on + 1).in_time_zone
      Blocker.where(story_id: summary.blocked.keys, created_at: ...ends).where("ended_at IS NULL OR ended_at >= ?", ends)
             .includes(blocking_story: :project).order(:id).group_by(&:story_id)
    end
    @reasons.fetch(story.id, []).reject { |blocker| ended_by_its_story?(blocker) }.map { |blocker| words_of(blocker, story) }.join(" · ")
  end

  def empty?
    summary.empty?
  end

  # The days of a week that have come, the latest first.
  def days_of(week)
    week.days.select { |date| date <= today }.reverse.map { |date| Period.day(date) }
  end

  def this_week
    Period.week(today)
  end

  def summary_of(period)
    @done.summary(period)
  end

  def points_of(week)
    Story.where(id: summary_of(week).accepted).sum(:estimate)
  end

  def earlier_weeks
    @done.points_before(this_week)
  end

  private

  # A copy of one space names nothing of another, where a project may have gone since (rule 23).
  def words_of(blocker, story)
    blocking = blocker.blocking_story
    return I18n.t("summaries.another_story") if space && blocking && blocking.project.space_id != space.id

    blocker.words(story.project_id)
  end

  # The same reading as the summary's: the story it waits for, as it is today, was accepted or archived, alone or with its
  # project, by the period's end.
  def ended_by_its_story?(blocker)
    blocking = blocker.blocking_story or return false
    ended_on = [ blocking.accepted_on, blocking.archived_at&.to_date, blocking.project.archived_at&.to_date ].compact.min
    !ended_on.nil? && ended_on <= period.ends_on
  end

  def summary
    @summary ||= summary_of(period)
  end

  def stories
    @stories ||= Story.where(id: summary.accepted + summary.progressed.keys + summary.blocked.keys).includes(:project).index_by(&:id)
  end

  def date_from(text)
    date = Date.iso8601(text.to_s)
    date if date.between?(FIRST_DAY, today)
  rescue ArgumentError
    nil
  end
end
