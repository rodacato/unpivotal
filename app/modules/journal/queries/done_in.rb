module Journal
  module Queries
    # What was done in the days and weeks of one space, or of all of them. It reads the history and changes nothing.
    class DoneIn
      def initialize(space: nil)
        @space = space
        @weeks = {}
      end

      def summary(period)
        accepted_on, facts = week(period.week)
        Domain::Summary.of(period, accepted_on:, facts:, blockers:)
      end

      # The last day before another with something done in it. Skips the days where all was undone.
      def last_day_before(date)
        while (time = progress.where(created_at: ...date.in_time_zone).maximum(:created_at))
          date = time.to_date
          return date unless summary(Domain::Period.day(date)).empty?
        end
      end

      # Accepted points by week, the latest first, from the first progress to the week before another.
      def points_before(week)
        first = progress.minimum(:created_at)&.to_date or return {}

        points = stories.where(state: "accepted").group("date_trunc('week', accepted_on)::date").sum(:estimate)
        mondays = (Iteration.monday_of(first)...week.starts_on).step(7).to_a.reverse
        mondays.to_h { |monday| [ Domain::Period.week(monday), points.fetch(monday, 0) ] }
      end

      private

      # Reads a week once. An undo can come later than what it takes back, so the events go on after the week.
      def week(period)
        @weeks[period] ||= begin
          time = period.starts_on.in_time_zone...(period.ends_on + 1).in_time_zone
          events = Event.where(story_id: progress.where(created_at: time).select(:story_id), created_at: time.begin..).order(:id)
          facts = events.map { |event| Domain::Fact.new(id: event.id, story_id: event.story_id, kind: event.kind, actor: event.actor, on: event.created_at.to_date) }
          [ stories.where(state: "accepted", accepted_on: period.days).pluck(:id, :accepted_on).to_h, Domain::Progress.standing(facts) ]
        end
      end

      # A story stops being blocked when it is accepted or archived, whatever its blockers say.
      def blockers
        @blockers ||= Blocker.joins(:story).merge(stories).pluck(:story_id, :created_at, :ended_at, "stories.archived_at", "stories.accepted_on")
                             .map do |story_id, from, *ends, accepted_on|
          Domain::Blocked.new(story_id:, from: from.to_date, until: [ *ends.compact.map(&:to_date), accepted_on ].compact.min)
        end
      end

      def progress
        events = Event.where(kind: Domain::Progress::KINDS, actor: Domain::Progress::BY)
        @space ? events.where(space_id: @space.id) : events
      end

      def stories
        @space ? Story.joins(:project).where(projects: { space_id: @space.id }) : Story.all
      end
    end
  end
end
