# Stories of one project that go together. Its place among the epics moves no story (rule 31).
class Epic < ApplicationRecord
  belongs_to :project
  has_many :stories, dependent: :restrict_with_error

  normalizes :name, with: ->(name) { name.squish }
  # A quote would end epic:"…" in a search, which is how an epic opens its stories.
  validates :name, presence: true, length: { maximum: 80 }, uniqueness: { scope: :project_id, case_sensitive: false }, format: { without: /"/ }
  validates :description, length: { maximum: 2_000 }

  scope :in_order, -> { order(:position, :id) }

  # A new one after the others, to be called on the epics of a project.
  def self.at_the_end(**facts) = new(position: (maximum(:position) || 0) + 1, **facts)

  # The stories of its project that it could still take: neither accepted, archived nor already in it.
  def stories_to_bring
    project.stories.kept.where.not(state: "accepted").where.not(id: stories.select(:id)).order(:number)
  end
end
