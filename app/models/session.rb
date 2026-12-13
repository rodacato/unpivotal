class Session < ApplicationRecord
  LIFETIME = 14.days

  belongs_to :owner

  scope :active, -> { where(created_at: LIFETIME.ago..) }
  scope :expired, -> { where(created_at: ...LIFETIME.ago) }
end
