# What opens the app to an agent on one computer. Only its digest is kept.
class AgentToken < ApplicationRecord
  PREFIX = "unpivotal_"

  belongs_to :agent

  scope :live, -> { where(revoked_at: nil) }

  normalizes :computer, with: ->(name) { name.squish }
  validates :computer, presence: true, length: { maximum: 60 }
  validates :computer, uniqueness: { scope: :agent_id, conditions: -> { live }, case_sensitive: false }, on: :create

  # The token that was just created, and the only time that its text can be read.
  attr_reader :text

  def self.issue(agent, computer:)
    agent.tokens.build(computer:).tap { |token| token.write_text && token.save }
  end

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

  def live? = revoked_at.nil?
  def revoke = update!(revoked_at: Time.current)

  # A minute is precise enough to see if it is in use, and spares a write for each request.
  def used
    update_columns(last_used_at: Time.current) if last_used_at.nil? || last_used_at < 1.minute.ago
  end
end
