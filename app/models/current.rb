class Current < ActiveSupport::CurrentAttributes
  attribute :session

  def actor = session.owner.actor
end
