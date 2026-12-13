class Project < ApplicationRecord
  PANELS = %w[current backlog icebox].freeze

  belongs_to :space
  has_many :stories, dependent: :restrict_with_error
  has_many :pauses, class_name: "ProjectPause", dependent: :delete_all

  normalizes :name, with: ->(name) { name.squish }
  validates :name, presence: true, length: { maximum: 80 }, uniqueness: { scope: :space_id, case_sensitive: false }
  validates :starting_velocity, numericality: { only_integer: true, in: 1..100 }

  def paused?
    pauses.any?(&:open?)
  end
end
