# Fails any example in which app code outside the commands and the adapters writes a story, a note or an event.
module OnlyCommandsWriteStories
  Broken = Class.new(StandardError)
  WRITE = /\A\s*(?:INSERT INTO|UPDATE|DELETE FROM) "(stories|notes|events)"/

  def self.check(sql, stack)
    table = sql[WRITE, 1]
    ours = stack.select { |path| path.include?("/app/") && !path.include?("/gems/") }
    return if table.nil? || ours.empty? || ours.any? { |path| path.match?(%r{/app/(commands|modules/\w+/adapters)/}) }

    raise Broken, "#{ours.first} writes #{table} outside the commands and the adapters"
  end
end

ActiveSupport::Notifications.subscribe("sql.active_record") do |event|
  OnlyCommandsWriteStories.check(event.payload[:sql], caller_locations.map(&:path))
end
