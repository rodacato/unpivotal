# What opens the app to an agent on one computer. Only its digest is kept.
class AgentToken < ApplicationRecord
  PREFIX = "unpivotal_"

  belongs_to :agent
  # Neither of them is the whole board. A scope is chosen once: to widen it, the owner creates another token.
  belongs_to :space, optional: true
  belongs_to :project, optional: true
  # What it can do is chosen once too. Every token reads; can adds notes, bugs (stories of type bug, into the Icebox)
  # or work, which is all that an agent does. only_notes is kept for the previous version, which reads it alone.
  CAN = %w[notes bugs work].freeze
  attr_readonly :space_id, :project_id, :only_notes, :can

  before_create { self.only_notes = !works? }

  scope :live, -> { where(revoked_at: nil) }

  normalizes :computer, with: ->(name) { name.squish }
  validates :computer, presence: true, length: { maximum: 60 }
  validates :computer, uniqueness: { scope: :agent_id, conditions: -> { live }, case_sensitive: false }, on: :create

  # The token that was just created, and the only time that its text can be read.
  attr_reader :text

  def self.issue(agent, computer:, space: nil, project: nil, can: %w[work])
    agent.tokens.build(computer:, space:, project:, can: CAN & can).tap { |token| token.write_text && token.save }
  end

  # A token that the previous version created has no can, and is what only_notes says, as it was there.
  def can = super || (only_notes ? %w[notes] : %w[work])

  # Work includes everything else, so such a token is a whole agent.
  def works? = can.include?("work")
  def leaves_notes? = works? || can.include?("notes")
  def reports_bugs? = works? || can.include?("bugs")
  def only_reads? = can.empty?

  # The one that a text opens, unless it was revoked or its agent is off.
  def self.opened_by(text)
    live.joins(:agent).where(agents: { turned_off_at: nil }).find_by(digest: digest_of(text))
  end

  def self.revoke_all = live.update_all(revoked_at: Time.current)

  def self.digest_of(text) = Digest::SHA256.hexdigest(text.to_s)

  def write_text
    @text = "#{PREFIX}#{SecureRandom.base58(40)}"
    self.digest = self.class.digest_of(@text)
  end

  # What the agent can reach. Outside it, nothing exists for this token.
  def projects = scope.active

  # The same, with the projects that the owner archived.
  def scope
    return Project.where(id: project_id) if project_id
    return Project.where(space_id:) if space_id

    Project.all
  end

  # Where it may create a project: none with a token of one project.
  def spaces
    return Space.none if project_id
    return Space.where(id: space_id) if space_id

    Space.all
  end

  def whole_board? = space_id.nil? && project_id.nil?

  def live? = revoked_at.nil?
  def revoke = update!(revoked_at: Time.current)

  # A minute is precise enough to see if it is in use, and spares a write for each request.
  def used
    update_columns(last_used_at: Time.current) if last_used_at.nil? || last_used_at < 1.minute.ago
  end
end
