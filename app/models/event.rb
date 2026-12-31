# A fact that already happened. The database also refuses to change or delete one.
# space and project are where it happened, and either may be purged later. Where its story is now, the story says.
class Event < ApplicationRecord
  belongs_to :space
  belongs_to :project
  belongs_to :story

  def readonly?
    persisted?
  end
end
