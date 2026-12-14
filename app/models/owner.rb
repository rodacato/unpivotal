class Owner < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :delete_all
  has_many :identities, dependent: :delete_all

  validates :password, length: { minimum: 12 }, allow_nil: true

  # For whoever only uses GitHub, and never needs to know a password.
  def self.create_without_password!
    create!(password: SecureRandom.base58(32))
  end

  # Lets one GitHub account in, in place of any other.
  def let_in_from_git_hub(uid)
    transaction do
      identities.find_or_initialize_by(provider: Identity::GIT_HUB).update!(uid:)
      sessions.delete_all
    end
    self
  end

  # How the history names them. Events are never rewritten, so this value stays.
  def actor = Stories::Domain::Rules::OWNER
end
