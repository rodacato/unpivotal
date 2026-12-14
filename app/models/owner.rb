class Owner < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :delete_all
  has_many :identities, dependent: :delete_all

  validates :password, length: { minimum: 12 }, allow_nil: true

  # For whoever only uses GitHub.
  def self.password_nobody_knows = SecureRandom.base58(32)

  # Lets one GitHub account in, in place of any other.
  def self.let_in_from_git_hub(uid)
    transaction do
      owner = first || create!(password: password_nobody_knows)
      owner.identities.find_or_initialize_by(provider: Identity::GIT_HUB).update!(uid:)
      owner.sessions.delete_all
      owner
    end
  end

  # How the history names them. Events are never rewritten, so this value stays.
  def actor = Stories::Domain::Rules::OWNER
end
