class Owner < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :delete_all

  validates :password, length: { minimum: 12 }, allow_nil: true
end
