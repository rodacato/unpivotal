# Who does something, as the history names them. The owner, the import and a project that changes space have only an id. An agent also says what it was
# that day: its name, its tool, its role and the model that it declares. order is the words with which the owner asked it for
# what it does, when only the owner decides that.
Actor = Data.define(:id, :name, :tool, :role, :model, :order) do
  def initialize(id:, name: nil, tool: nil, role: nil, model: nil, order: nil)
    super
  end

  def self.agent(handle, **facts) = new(id: "#{Actor::AGENT}#{handle}", **facts)

  # Who did what an event tells.
  def self.of(event)
    new(id: event.actor, **event.data.fetch("author", {}).slice("name", "tool", "role", "model", "order").transform_keys(&:to_sym))
  end

  def owner? = id == Actor::OWNER.id
  def agent? = id.to_s.start_with?(Actor::AGENT)

  # Whether they can do what only the owner decides: the owner, or an agent that brings their words.
  def decides? = owner? || (agent? && !order.nil?)

  # The same one, whatever the model or the order.
  def member = with(model: nil, order: nil)

  # Whether what they do counts as progress.
  def counts? = !Actor::UNCOUNTED.include?(id)

  # What an event keeps of them besides the id.
  def author = agent? ? { author: to_h.except(:id).compact } : {}
end

# Events are never rewritten, so these values stay.
Actor::AGENT = "agent:"
Actor::OWNER = Actor.new(id: "owner")
Actor::IMPORT = Actor.new(id: "import")
Actor::PROJECT_MOVE = Actor.new(id: "project_move")
Actor::UNCOUNTED = [ Actor::IMPORT.id, Actor::PROJECT_MOVE.id ].freeze
