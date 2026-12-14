class Owner < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :delete_all
  has_many :identities, dependent: :delete_all

  validates :password, length: { minimum: 12 }, allow_nil: true

  # How the history names them. Events are never rewritten, so this value stays.
  def actor = Stories::Domain::Rules::OWNER
end
