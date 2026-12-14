# Who does something, as the history names them. The owner and the import have only an id. An agent also says what it was
# that day: its name, its tool, its role and the model that it declares.
Actor = Data.define(:id, :name, :tool, :role, :model) do
  def initialize(id:, name: nil, tool: nil, role: nil, model: nil)
    super
  end

  def self.agent(handle, **facts) = new(id: "#{Actor::AGENT}#{handle}", **facts)

  # Who did what an event tells.
  def self.of(event)
    new(id: event.actor, **event.data.fetch("author", {}).slice("name", "tool", "role", "model").transform_keys(&:to_sym))
  end

  def owner? = id == Actor::OWNER.id
  def agent? = id.to_s.start_with?(Actor::AGENT)

  # Whether what they do counts as progress.
  def counts? = !Actor::UNCOUNTED.include?(id)

  # What an event keeps of them besides the id.
  def author = agent? ? { author: to_h.except(:id).compact } : {}
end

# Events are never rewritten, so these values stay.
Actor::AGENT = "agent:"
Actor::OWNER = Actor.new(id: "owner")
Actor::IMPORT = Actor.new(id: "import")
Actor::UNCOUNTED = [ Actor::IMPORT.id ].freeze
