class WeekOff < ApplicationRecord
  self.table_name = "weeks_off"

  normalizes :starts_on, with: ->(date) { Iteration.monday_of(date) }
  validates :starts_on, presence: true, uniqueness: true

  scope :in_order, -> { order(:starts_on) }

  def self.mondays
    pluck(:starts_on)
  end
end
