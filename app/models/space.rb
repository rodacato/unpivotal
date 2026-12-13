class Space < ApplicationRecord
  has_many :projects, dependent: :restrict_with_error

  normalizes :name, with: ->(name) { name.squish }
  validates :name, presence: true, length: { maximum: 60 }, uniqueness: { case_sensitive: false }
end
