require "json"

# Keeps stories in memory, so a use case can be tested without a database.
class MemoryStore
  include Stories::Ports::Store

  Event = Data.define(:id, :story_id, :kind, :data, :actor, :created_at)

  attr_reader :events, :texts, :notes, :tasks

  def initialize(*stories)
    @stories = stories.to_h { |story| [ story.id, story ] }
    @texts = Hash.new { |texts, id| texts[id] = { "title" => "Título", "description" => "" } }
    @notes = {}
    @tasks = {}
    @last_task = 0
    @images = {}
    @last_image = 0
    @labels = Hash.new { |labels, id| labels[id] = [] }
    @blockers = {}
    @waits = {}
    @events = []
    @kept = {}
    ids = ->(list) { stories.select { |story| story.list == list && !story.archived }.map(&:id) }
    states = stories.select { |story| story.list == "current" }.to_h { |story| [ story.id, story.state ] }
    @lists = Stories::Domain::Lists.new(**%w[icebox current backlog].to_h { |list| [ list.to_sym, ids.(list) ] }, states:)
  end

  attr_reader :lists

  def find(id) = @stories.fetch(id)

  def add_story(_project_id, change, title:, description:, actor:, now:)
    story = change.story.with(id: @stories.keys.max.to_i + 1)
    @stories[story.id] = story
    @texts[story.id] = { "title" => title, "description" => description }
    @lists = @lists.put(story, change.place)
    tell(story.id, change.event, { after: story.to_h.slice(:type, :list, :estimate), place: { after: @lists.before(story).first } }, actor:, now:)
  end

  def change_story(id, actor:, now:)
    from, lists = find(id), @lists
    change = yield from, lists
    return change if change.is_a?(Stories::Domain::Refusal)

    @stories[id] = change.story
    @lists = lists.put(change.story, change.place) if change.place
    tell(id, change.event, change.data(from:, lists:), actor:, now:)
  end

  def edit_text(id, field:, actor:, now:)
    told = @events.select { |event| event.story_id == id && event.kind == "edited" && event.data["field"] == field }
    edit = yield @texts[id][field], told.last
    return edit if edit.is_a?(Stories::Domain::Refusal)

    save_text(id, edit, { field: }, actor:, now:)
    edit
  end

  def restore_text(event_id, actor:, now:)
    told = event(event_id)
    edit = yield @texts[told.story_id][told.data["field"]], @kept.fetch(event_id)
    return edit if edit.is_a?(Stories::Domain::Refusal)

    save_text(told.story_id, edit, { field: told.data["field"], restored: true }, actor:, now:)
  end

  def add_note(story_id, note, actor:, now:)
    id = @notes.size + 1
    @notes[id] = { story_id:, body: note.text, lesson: note.lesson, review: note.review }
    tell(story_id, "note_added", { note_id: id }, actor:, now:)
  end

  def change_note(id, actor:, now:)
    note = @notes.fetch(id)
    edit = yield note[:body], note[:lesson]
    return edit if edit.is_a?(Stories::Domain::Refusal)
    return unless edit.told

    note.merge!(body: edit.text, lesson: edit.lesson)
    tell(note[:story_id], "note_corrected", { note_id: id }, actor:, now:)
  end

  def labels_of(story_id) = @labels[story_id].sort

  def add_label(story_id, name, actor:, now:)
    return Stories::Domain::Refusal.new(:archived) if find(story_id).archived
    return if @labels[story_id].include?(name)

    @labels[story_id] << name
    tell(story_id, "label_added", { name: }, actor:, now:)
  end

  def remove_label(story_id, name, actor:, now:)
    return Stories::Domain::Refusal.new(:archived) if find(story_id).archived
    return unless @labels[story_id].delete(name)

    tell(story_id, "label_removed", { name: }, actor:, now:)
  end

  def open_tasks(story_id)
    @tasks.values.count { |task| task[:story_id] == story_id && !task[:item].done }
  end

  # Every story here is of one project, whose epics a spec gives.
  attr_writer :epics

  def epics_of(_story_id) = @epics || []

  def add_tasks(story_id, tasks, actor:, now:)
    return Stories::Domain::Refusal.new(:archived) if find(story_id).archived

    ids = tasks.map { |task| (@last_task += 1).tap { |id| @tasks[id] = { story_id:, item: task } } }
    tell(story_id, "tasks_added", { task_ids: ids }, actor:, now:)
  end

  def change_task(id, actor:, now:)
    task = @tasks[id] or return Stories::Domain::Refusal.new(:task_gone)
    return Stories::Domain::Refusal.new(:archived) if find(task[:story_id]).archived

    edit = yield task[:item]
    return edit if edit.is_a?(Stories::Domain::Refusal)
    return unless edit.event

    task[:item] = edit.item
    tell(task[:story_id], edit.event, { task_id: id }, actor:, now:)
  end

  def add_image(story_id, image, actor:, now:)
    return Stories::Domain::Refusal.new(:archived) if find(story_id).archived

    @images[id = (@last_image += 1)] = { story_id:, item: image }
    tell(story_id, "image_added", { image_id: id, filename: image.filename }, actor:, now:)
  end

  def remove_image(id, actor:, now:)
    image = @images[id] or return Stories::Domain::Refusal.new(:image_gone)
    return Stories::Domain::Refusal.new(:archived) if find(image[:story_id]).archived

    @images.delete(id)
    tell(image[:story_id], "image_removed", { image_id: id, filename: image[:item].filename }, actor:, now:)
  end

  def remove_task(id, actor:, now:)
    task = @tasks[id] or return Stories::Domain::Refusal.new(:task_gone)
    return Stories::Domain::Refusal.new(:archived) if find(task[:story_id]).archived

    @tasks.delete(id)
    tell(task[:story_id], "task_removed", { task_id: id, body: task[:item].body }, actor:, now:)
  end

  def block_story(id, actor:, now:)
    reason = yield find(id)
    return reason if reason.is_a?(Stories::Domain::Refusal)

    @blockers[blocker_id = @blockers.size + 1] = id
    @stories[id] = find(id).with(blocked: true)
    tell(id, "blocked", { blocker_id: }, actor:, now:)
  end

  def block_by_story(id, blocking_id:, actor:, now:)
    blocking = yield find(id), @waits.values
    return blocking if blocking.is_a?(Stories::Domain::Refusal)

    @blockers[blocker_id = @blockers.size + 1] = id
    @waits[blocker_id] = [ id, blocking ]
    @stories[id] = find(id).with(blocked: true)
    tell(id, "blocked", { blocker_id: }, actor:, now:)
  end

  def unblock_story(blocker_id, actor:, now:)
    id = @blockers[blocker_id] or return Stories::Domain::Refusal.new(:already_so)

    @blockers[blocker_id] = nil
    @waits.delete(blocker_id)
    @stories[id] = find(id).with(blocked: @blockers.value?(id))
    tell(id, "unblocked", { blocker_id: }, actor:, now:)
  end

  def event(id) = @events.find { |event| event.id == id }

  def last_event(story_id, kinds:) = @events.reverse.find { |event| event.story_id == story_id && kinds.include?(event.kind) }

  private

  def save_text(id, edit, data, actor:, now:)
    @texts[id][data[:field]] = edit.text
    tell(id, "edited", data, actor:, now:).tap { |event| @kept[event.id] = edit.kept if edit.kept } if edit.told
  end

  # The data goes through JSON, as it does in the database.
  def tell(story_id, kind, data, actor:, now:)
    Event.new(id: @events.size + 1, story_id:, kind:, data: JSON.parse(JSON.generate(data.merge(actor.author))), actor: actor.id, created_at: now).tap { |event| @events << event }
  end
end
