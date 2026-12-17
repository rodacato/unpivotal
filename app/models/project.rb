class Project < ApplicationRecord
  PANELS = %w[current backlog icebox done blocked epics labels].freeze
  # Status and panel names stay in English, except those that the spec names in Spanish.
  PANEL_NAMES = { "blocked" => "Bloqueadas", "labels" => "Etiquetas" }.freeze

  def self.panel_name(panel) = PANEL_NAMES.fetch(panel) { panel.capitalize }

  belongs_to :space
  has_many :stories, dependent: :restrict_with_error
  has_many :notes, through: :stories
  has_many :labels, -> { order(:name) }, dependent: :restrict_with_error
  has_many :epics, -> { in_order }, dependent: :restrict_with_error
  has_many :pauses, class_name: "ProjectPause", dependent: :delete_all

  normalizes :name, with: ->(name) { name.squish }
  normalizes :repository, with: ->(text) { Repository.address(text) }
  validates :name, presence: true, length: { maximum: 80 }, uniqueness: { scope: :space_id, case_sensitive: false }
  validates :starting_velocity, numericality: { only_integer: true, in: 1..100 }
  validates :repository, format: { with: Repository::FORMAT }, length: { maximum: 200 }, uniqueness: true, allow_nil: true

  def paused?
    pauses.any?(&:open?)
  end
end
