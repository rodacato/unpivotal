class Blocker < ApplicationRecord
  belongs_to :story
  belongs_to :blocking_story, class_name: "Story", optional: true

  scope :not_ended, -> { where(ended_at: nil) }
  # A story blocker pauses while the story it waits for is accepted or archived, alone or with its project, and comes back if that is undone (rule 18).
  scope :blocking_now, -> {
    not_ended.where("blockers.blocking_story_id IS NULL OR EXISTS (SELECT FROM stories blocking JOIN projects ON projects.id = blocking.project_id " \
                    "WHERE blocking.id = blockers.blocking_story_id AND blocking.state <> 'accepted' AND blocking.archived_at IS NULL " \
                    "AND projects.archived_at IS NULL)")
  }

  # The pairs [waiting, blocking] of every story blocker of the space that has not ended, paused ones included.
  def self.waits_in(space_id)
    not_ended.where.not(blocking_story_id: nil).joins(story: :project).where(projects: { space_id: }).pluck(:story_id, :blocking_story_id)
  end

  # The story that waits or the one it waits for is done or put away, so nothing waits today.
  def settled?
    [ story, blocking_story ].compact.any? { |story| story.state == "accepted" || story.archived_at }
  end

  def paused?
    !blocking_story.nil? && (blocking_story.state == "accepted" || !blocking_story.archived_at.nil? || blocking_story.project.archived?)
  end

  # How the story in project_id, the one that waits, names it: "#14" in its own project, "knotty #3" in another, or the sentence.
  def words(project_id)
    blocking_story.nil? ? reason : blocking_story.reference_from(project_id)
  end
end
