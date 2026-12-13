# A fact that already happened. The database also refuses to change or delete one.
class Event < ApplicationRecord
  belongs_to :space
  belongs_to :project
  belongs_to :story

  def readonly?
    persisted?
  end
end
