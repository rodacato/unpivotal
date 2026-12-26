class Story < ApplicationRecord
  belongs_to :project
  belongs_to :epic, optional: true
  has_many :notes, -> { order(created_at: :desc, id: :desc) }, dependent: :restrict_with_error
  has_many :tasks, -> { order(:position, :id) }, dependent: :restrict_with_error
  has_many :images, -> { in_order }, dependent: :restrict_with_error
  has_many :story_labels, dependent: :restrict_with_error
  has_many :labels, -> { order(:name) }, through: :story_labels
  has_many :story_aliases, dependent: :restrict_with_error
  has_many :blockers, -> { blocking_now.order(:id) }, dependent: :restrict_with_error
  has_many :standing_blockers, -> { not_ended.order(:id) }, class_name: "Blocker"
  has_many :holding_blockers, -> { blocking_now.order(:id) }, class_name: "Blocker", foreign_key: :blocking_story_id, inverse_of: :blocking_story
  has_many :events, -> { order(:id) }, dependent: :restrict_with_error
  has_many :replaced_texts, dependent: :restrict_with_error

  LABELS_IN_A_ROW = 3

  scope :kept, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil).order(archived_at: :desc) }
  scope :in_order, -> { order(:position, :id) }
  scope :accepted, -> { where(state: "accepted") }

  # The stories that wait for this one now and can still move. An archived project leaves every list (rule 13).
  def waiting_stories
    Story.kept.where(project: Project.active).where.not(state: "accepted").where(id: holding_blockers.select(:story_id)).includes(:project).order(:project_id, :number).to_a
  end

  # "#14" seen from its own project, "Tienda #14" from another one.
  def reference_from(project_id)
    project_id == self.project_id ? "##{number}" : "#{project.name} ##{number}"
  end

  # What an undo would take back. There is nothing after another undo.
  def change_to_undo
    event = events.where(kind: [ *Stories::Domain::Rules::UNDOABLE, "undone" ]).last
    event unless event&.kind == "undone"
  end

  def facts
    Stories::Domain::Facts.new(
      id:, type: story_type, state:, list:, estimate:, rejection_reason:, accepted_on:, archived: archived_at.present?, blocked: blockers.any?, release_on:,
      epic_id:, pull_request:
    )
  end
end
