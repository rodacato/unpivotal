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
  has_many :repositories, -> { order(:id) }, class_name: "ProjectRepository", dependent: :delete_all, autosave: true, inverse_of: :project

  scope :active, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }

  normalizes :name, with: ->(name) { name.squish }
  validates :name, presence: true, length: { maximum: 80 }, uniqueness: { scope: :space_id, case_sensitive: false }
  validates :starting_velocity, numericality: { only_integer: true, in: 1..100 }
  validates :language, inclusion: { in: Language.codes }

  # What agents follow when they write in this project. A new preference is one more key.
  def preferences
    { language: Language.name_of(language) }
  end

  # The repositories as the settings write them, one for each line.
  def repository_lines
    @repository_lines || repositories.map(&:address).join("\n")
  end

  # What the page showed when it was opened, so a refused save still knows it.
  def repositories_shown
    @repositories_shown || repositories.map(&:address).join("\n")
  end

  # They are saved, or refused, with the project. Only what the page showed and the owner took out goes: an agent may have
  # added another since it was opened.
  def write_repositories(text, shown:)
    @repository_lines, @repositories_shown = text, shown
    written = addresses_in(text)
    taken_out = addresses_in(shown) - written
    repositories.each { |kept| kept.mark_for_destruction if taken_out.include?(kept.address) }
    (written - repositories.map(&:address)).each { |address| repositories.build(address:) }
  end

  def paused?
    pauses.any?(&:open?)
  end

  def archived? = !archived_at.nil?

  # It is paused while it is archived, so those weeks do not lower its velocity once it is back.
  def archive
    with_lock do
      next if archived?

      update!(archived_at: Time.current)
      pauses.create!(paused_on: Date.current) unless paused?
    end
  end

  # A pause from before it was archived stays, as the owner left it. Back in the same week, it was never away: a pause would
  # take the whole week out of the velocity.
  def restore
    with_lock do
      next unless archived?

      meanwhile = pauses.where(resumed_on: nil, created_at: archived_at..)
      meanwhile.where(paused_on: Iteration.monday_of(Date.current)..).delete_all
      meanwhile.update_all(resumed_on: Date.current)
      update!(archived_at: nil)
    end
  end

  private

  def addresses_in(text)
    text.lines.map(&:strip).compact_blank.map { |line| Repository.address(line) || line }.uniq
  end
end
