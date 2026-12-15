class Story < ApplicationRecord
  belongs_to :project
  has_many :notes, -> { order(created_at: :desc, id: :desc) }, dependent: :restrict_with_error
  has_many :blockers, -> { blocking_now.order(:id) }, dependent: :restrict_with_error
  has_many :standing_blockers, -> { not_ended.order(:id) }, class_name: "Blocker"
  has_many :events, -> { order(:id) }, dependent: :restrict_with_error

  scope :kept, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil).order(archived_at: :desc) }
  scope :in_order, -> { order(:position, :id) }
  scope :accepted, -> { where(state: "accepted") }

  def facts
    Stories::Domain::Facts.new(
      id:, type: story_type, state:, list:, estimate:, rejection_reason:, accepted_on:, archived: archived_at.present?, blocked: blockers.any?
    )
  end
end
