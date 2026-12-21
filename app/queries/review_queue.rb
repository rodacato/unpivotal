# What waits for the owner: the stories in Delivered, since their last delivery and with the review given after it, and
# those in Finished that wait for a deploy. Chores are accepted when finished and releases are not reviewed, so only
# features and bugs wait here.
class ReviewQueue
  TYPES = %w[feature bug].freeze

  # since is when the story reached its state, for the last time that was not undone. review is the latest note with a
  # result given after that, or nil.
  Waiting = Data.define(:story, :since, :review)

  def initialize(stories)
    # An archived project leaves every list, so what it left in Delivered waits for nobody.
    @stories = stories.kept.where(story_type: TYPES).where(project_id: Project.active.select(:id))
  end

  # The one that waits longest first.
  def delivered
    @delivered ||= waiting_in("delivered").map { |story, since| Waiting.new(story:, since:, review: review_after(story, since)) }
  end

  def finished
    @finished ||= waiting_in("finished").map { |story, since| Waiting.new(story:, since:, review: nil) }
  end

  private

  def waiting_in(state)
    stories = @stories.where(state:).includes(project: :space).to_a
    reached = reached_at(stories.map(&:id), state)
    stories.map { |story| [ story, reached[story.id] ] }.select(&:last).sort_by(&:last)
  end

  # When each story last reached a state through an event that no undo took back.
  def reached_at(story_ids, kind)
    events = Event.where(story_id: story_ids).where.not(kind: Journal::Domain::Progress::NEVER_UNDONE).order(:id).group_by(&:story_id)
    events.transform_values do |story_events|
      standing = story_events - Journal::Domain::Progress.undone_in(story_events)
      standing.reverse.find { |event| event.kind == kind }&.created_at
    end
  end

  def review_after(story, since)
    reviews.fetch(story.id, []).find { |note| note.created_at > since }
  end

  def reviews
    @reviews ||= Note.where(story_id: @stories.where(state: "delivered").select(:id)).where.not(review: nil)
                     .order(created_at: :desc, id: :desc).group_by(&:story_id)
  end
end
