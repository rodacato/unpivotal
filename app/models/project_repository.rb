# Where part of the code of a project is, so an agent that works there finds it. Nobody asks that address for anything.
class ProjectRepository < ApplicationRecord
  belongs_to :project

  # What is no address stays as it was written, so the problem can name it.
  normalizes :address, with: ->(text) { Repository.address(text) || text.strip }
  validates :address, format: { with: Repository::FORMAT }, length: { maximum: 200 }, uniqueness: true
end
