class ProjectPause < ApplicationRecord
  belongs_to :project

  def open?
    resumed_on.nil?
  end
end
