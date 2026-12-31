class Project < ApplicationRecord
  PANELS = %w[current backlog icebox done blocked epics labels].freeze
  # A panel is named by its key in PANELS everywhere but on screen. In Spanish its name stays in English, except those
  # that the spec names in Spanish.
  def self.panel_name(panel) = I18n.t("panels.#{panel}")

  belongs_to :space
  has_many :stories, dependent: :restrict_with_error
  has_many :notes, through: :stories
  has_many :labels, -> { order(:name) }, dependent: :restrict_with_error
  has_many :epics, -> { in_order }, dependent: :restrict_with_error
  has_many :pauses, class_name: "ProjectPause", dependent: :delete_all
  has_one :logo, class_name: "ProjectLogo", dependent: :delete
  has_many :repositories, -> { order(:id) }, class_name: "ProjectRepository", dependent: :delete_all, autosave: true, inverse_of: :project

  scope :active, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }

  normalizes :name, with: ->(name) { name.squish }
  validates :name, presence: true, length: { maximum: 80 }, uniqueness: { scope: :space_id, case_sensitive: false }
  validates :starting_velocity, numericality: { only_integer: true, in: 1..100 }
  normalizes :mark_letters, with: ->(letters) { ProjectMark.clean(letters).presence }
  validates :mark_letters, length: { in: ProjectMark::LETTERS }, allow_nil: true
  validates :mark_color, inclusion: { in: ProjectMark::COLORS.keys }, allow_nil: true
  validates :language, inclusion: { in: Language.codes }

  # It asks and does not prevent: the app reads no text to refuse it.
  CONFIDENTIAL = "This project is confidential. In everything that you write on the board, write no data of clients or people, credentials, " \
                 "code, logs or traces, and no internal addresses besides the repository. Say what happens in general words, and leave the " \
                 "detail where the work is. This also holds when you copy the words of the owner, in order or in the reason of a reject: " \
                 "put [...] in place of each such part and copy the rest as it is.".freeze

  # What agents follow when they write in this project. A new preference is one more key.
  def preferences
    { language: Language.name_of(language), confidential: (CONFIDENTIAL if confidential?) }.compact
  end

  # What it is drawn with while it has no logo. A name without letters still needs one.
  def letters = mark_letters || ProjectMark.letters_from(name_was || name).presence || "?"
  def color = ProjectMark::COLORS.key?(mark_color) ? mark_color : ProjectMark.color_for(id)

  # Saves the settings with the logo that came with them, or none of it. data is nil when no file was chosen.
  def save_with_logo(data, remove: false)
    if data
      validate
      # A file is not sent back to the page, so one that was good has to be chosen again.
      problem = ProjectLogo.problem_with(data) || (:choose_again if errors.any?)
      return errors.add(:logo, problem) && false if problem
    end

    transaction { save && (data ? put_logo(data) : !remove || remove_logo) }
  end

  def put_logo(data)
    with_lock do
      ProjectLogo.where(project_id: id).delete_all
      ProjectLogo.create!(project: self, content_type: ProjectLogo.kind_of(data), byte_size: data.bytesize, data:)
      update!(logo_version: ProjectLogo.version_of(data))
    end
  end

  def remove_logo
    with_lock do
      ProjectLogo.where(project_id: id).delete_all
      update!(logo_version: nil)
    end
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

  # Those that have not ended and tie one of its stories to one of another project, whichever of the two waits.
  def blockers_with_other_projects
    own = Story.where(project_id: id).select(:id)
    Blocker.where(story_id: own).where.not(blocking_story_id: own)
           .or(Blocker.where(blocking_story_id: own).where.not(story_id: own))
           .not_ended.includes(story: :project, blocking_story: :project).order(:id)
  end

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
