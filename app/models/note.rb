class Note < ApplicationRecord
  belongs_to :story

  scope :lessons, -> { where(lesson: true).order(created_at: :desc, id: :desc) }
end
