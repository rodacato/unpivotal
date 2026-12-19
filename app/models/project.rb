class Project < ApplicationRecord
  PANELS = %w[current backlog icebox done blocked epics labels].freeze
  # Status and panel names stay in English, except those that the spec names in Spanish.
  PANEL_NAMES = { "blocked" => "Bloqueadas", "labels" => "Etiquetas" }.freeze

  def self.panel_name(panel) = PANEL_NAMES.fetch(panel) { panel.capitalize }

  # Its values moved to project_repositories. The column goes in the next release.
  self.ignored_columns += [ "repository" ]

  belongs_to :space
  has_many :stories, dependent: :restrict_with_error
  has_many :notes, through: :stories
  has_many :labels, -> { order(:name) }, dependent: :restrict_with_error
  has_many :epics, -> { in_order }, dependent: :restrict_with_error
  has_many :pauses, class_name: "ProjectPause", dependent: :delete_all
  has_many :repositories, -> { order(:id) }, class_name: "ProjectRepository", dependent: :delete_all, autosave: true, inverse_of: :project

  normalizes :name, with: ->(name) { name.squish }
  validates :name, presence: true, length: { maximum: 80 }, uniqueness: { scope: :space_id, case_sensitive: false }
  validates :starting_velocity, numericality: { only_integer: true, in: 1..100 }

  # The repositories as the settings write them, one for each line. They are saved, or refused, with the project.
  def repository_lines
    @repository_lines || repositories.map(&:address).join("\n")
  end

  def repository_lines=(text)
    @repository_lines = text
    written = text.lines.map(&:strip).compact_blank.map { |line| Repository.address(line) || line }.uniq
    repositories.each { |kept| kept.mark_for_destruction if written.exclude?(kept.address) }
    (written - repositories.map(&:address)).each { |address| repositories.build(address:) }
  end

  def paused?
    pauses.any?(&:open?)
  end
end
