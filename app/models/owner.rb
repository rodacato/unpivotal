class Owner < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :delete_all
  has_many :identities, dependent: :delete_all

  validates :password, length: { minimum: 12 }, allow_nil: true

  # Lets one GitHub account in, in place of any other. Whoever only uses GitHub never needs to know a password.
  def self.let_in_from_git_hub(uid)
    transaction do
      owner = first || create!(password: SecureRandom.base58(32))
      owner.identities.find_or_initialize_by(provider: Identity::GIT_HUB).update!(uid:)
      owner.sessions.delete_all
      owner
    end
  end

  # How the history names them. Events are never rewritten, so this value stays.
  def actor = Stories::Domain::Rules::OWNER
end
