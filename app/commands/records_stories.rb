# Saves what a rule decided: the story, its place and its event, together or not at all.
module RecordsStories
  private

  # Locks the project, reads the story again and asks the rule. Returns the event, or the Refusal.
  def change(story, actor:, now:)
    story.project.with_lock do
      outcome = yield story.reload.facts
      outcome.is_a?(Stories::Domain::Refusal) ? outcome : save(story, outcome, actor:, now:)
    end
  end

  def save(story, change, actor:, now:)
    before = story.facts.to_h
    after = change.story.to_h
    changed = after.keys.reject { |fact| before[fact] == after[fact] }
    data = { before: before.slice(*changed), after: after.slice(*changed) }
    data[:place] = { before: nearest_before(story) } if change.place

    story.update!(columns_from(change.story, archived_at: story.archived_at || now))
    if change.place
      put(story, change.place)
      data[:place][:after] = previous_in_list(story)
    end
    record(story, change.event, data, actor:, now:)
  end

  def record(story, kind, data, actor:, now:)
    project = story.project
    Event.create!(story:, project:, space_id: project.space_id, kind:, data:, actor:, created_at: now)
  end

  def columns_from(facts, archived_at:)
    facts.to_h.except(:id, :type, :archived).merge(story_type: facts.type, archived_at: (archived_at if facts.archived))
  end

  def put(story, place)
    ids = others_in_list(story)
    index = { top: 0, end: ids.size }.fetch(place) { (ids.index(place) || ids.size - 1) + 1 }
    ids.insert(index, story.id)
    Story.where(id: ids).update_all([ "position = array_position(ARRAY[?]::bigint[], id)", ids ])
    story.reload
  end

  def previous_in_list(story)
    nearest_before(story).first
  end

  # The closest one first. An undo uses the next when the closest has left the list.
  def nearest_before(story)
    Story.kept.where(project_id: story.project_id, list: story.list)
         .where("(position, id) < (?, ?)", story.position, story.id).in_order.reverse_order.limit(10).pluck(:id)
  end

  def plain(text)
    text.encode(universal_newline: true)
  end

  def others_in_list(story)
    Story.kept.where(project_id: story.project_id, list: story.list).where.not(id: story.id).in_order.pluck(:id)
  end
end
