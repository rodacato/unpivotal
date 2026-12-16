class StoryLabel < ApplicationRecord
  belongs_to :story
  belongs_to :label
end
