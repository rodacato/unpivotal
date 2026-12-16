class Label < ApplicationRecord
  belongs_to :project
  has_many :story_labels, dependent: :restrict_with_error
  has_many :stories, through: :story_labels
end
