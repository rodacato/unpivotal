# Fails any example in which app code outside the adapters writes a story, a task, a label, a note, a blocker or an event.
module OnlyAdaptersWriteStories
  Broken = Class.new(StandardError)
  WRITE = /\A\s*(?:INSERT INTO|UPDATE|DELETE FROM) "(stories|story_aliases|tasks|labels|story_labels|notes|blockers|events)"/

  def self.check(sql, stack)
    table = sql[WRITE, 1]
    ours = stack.select { |path| path.include?("/app/") && !path.include?("/gems/") }
    return if table.nil? || ours.empty? || ours.any? { |path| path.match?(%r{/app/modules/\w+/adapters/}) }

    raise Broken, "#{ours.first} writes #{table} outside the adapters"
  end
end

ActiveSupport::Notifications.subscribe("sql.active_record") do |event|
  OnlyAdaptersWriteStories.check(event.payload[:sql], caller_locations.map(&:path))
end
