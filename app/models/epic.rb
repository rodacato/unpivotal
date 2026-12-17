# Stories of one project that go together. Its place among the epics moves no story (rule 31).
class Epic < ApplicationRecord
  belongs_to :project
  has_many :stories, dependent: :restrict_with_error

  normalizes :name, with: ->(name) { name.squish }
  validates :name, presence: true, length: { maximum: 80 }, uniqueness: { scope: :project_id, case_sensitive: false }
  validates :description, length: { maximum: 2_000 }

  scope :in_order, -> { order(:position, :id) }
end
