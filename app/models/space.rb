class Space < ApplicationRecord
  has_many :projects, dependent: :restrict_with_error

  scope :in_order, -> { includes(:projects).order(:id) }

  normalizes :name, with: ->(name) { name.squish }
  validates :name, presence: true, length: { maximum: 60 }, uniqueness: { case_sensitive: false }

  # A space that already has that name, whatever its capitals, is the same space.
  def self.named(name)
    find_by("lower(name) = lower(?)", name.to_s.squish) || create(name:)
  end
end
