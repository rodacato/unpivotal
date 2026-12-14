# The outside of Importing, in memory.
class MemoryFiles
  include Importing::Ports::Files

  def initialize(**texts) = @texts = texts.transform_keys(&:to_s)
  def keep(text) = (@texts.size + 1).to_s.tap { |id| @texts[id] = text }
  def find(id) = @texts[id]
  def delete(id) = @texts.delete(id)
end

# Understands the items that the spec gives it, and refuses any other text.
class KnownBoard
  include Importing::Ports::Source
  include Dry::Monads[:result]

  def initialize(*items) = @board = Importing::Domain::Board.new(items:)
  def read(text) = text == "known" ? Success(@board) : Failure(Importing::Domain::Refusal.new(reason: :not_json))
end

class MemoryTracker
  include Importing::Ports::Tracker
  include Dry::Monads[:result]

  attr_reader :projects, :lists, :steps

  def initialize(refuses: nil)
    @refuses = refuses
    @projects = []
    @lists = { "current" => [], "backlog" => [], "icebox" => [] }
    @steps = {}
  end

  def all_or_nothing = yield
  def add_project(**project) = Success(@projects.push(project).size)

  def add_story(_project_id, item, panel:, steps: [])
    return Failure(Importing::Domain::Refusal.new(reason: :story_refused)) if item.title == @refuses

    panel == "backlog" ? @lists[panel].push(item.title) : @lists[panel].unshift(item.title)
    @steps[item.title] = steps
    Success(item.title)
  end
end
