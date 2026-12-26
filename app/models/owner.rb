class Owner < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :delete_all
  has_many :identities, dependent: :delete_all

  # Each name is written in its own language, so whoever cannot read the current one still finds theirs.
  LOCALES = { "es" => "Español", "en" => "English" }.freeze

  # Seconds between two refreshes of a board. Zero is off.
  REFRESH_EVERY = [ 15, 30, 60, 0 ].freeze

  validates :password, length: { minimum: 12 }, allow_nil: true
  validates :locale, inclusion: { in: LOCALES.keys }
  # The number is checked as it was written: a word would be read as zero, which turns it off.
  validates :refresh_every, numericality: { only_integer: true }, inclusion: { in: REFRESH_EVERY }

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

  def actor = Actor::OWNER
end
