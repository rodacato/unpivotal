# A member of the team that is a program, as the owner registered it. It can be turned off and never deleted, so nobody
# takes the handle that the history already names.
class Agent < ApplicationRecord
  ROLES = %w[implementation review].freeze

  has_many :tokens, -> { order(:id) }, class_name: "AgentToken", dependent: :restrict_with_error

  attr_readonly :handle

  normalizes :handle, with: ->(handle) { handle.strip.downcase }
  normalizes :name, :tool, with: ->(text) { text.squish }
  normalizes :role, with: ->(role) { role.presence }

  validates :handle, presence: true, length: { maximum: 40 }, uniqueness: true
  validates :handle, format: { with: /\A[a-z0-9]+(-[a-z0-9]+)*\z/ }, allow_blank: true
  validates :name, :tool, presence: true, length: { maximum: 40 }
  validates :role, inclusion: { in: ROLES }, allow_nil: true

  def self.in_order = includes(:tokens).order(:turned_off_at, :id)

  def on? = turned_off_at.nil?

  # model is what the agent says of itself, and order what it says that the owner asked. Nothing here can prove them.
  def actor(model: nil, order: nil)
    Actor.agent(handle, name:, tool:, role:, model: model.to_s.squish.first(80).presence, order: order.to_s.squish.first(500).presence)
  end
end
