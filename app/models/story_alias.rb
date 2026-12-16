class StoryAlias < ApplicationRecord
  belongs_to :project
  belongs_to :story
end
