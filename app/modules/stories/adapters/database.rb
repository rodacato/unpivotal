# Keeps the stories in PostgreSQL, through Active Record.
class Stories::Adapters::Database
  include Stories::Ports::Store
  include RecordsStories

  def change_story(id, actor:, now:, &rule)
    change(Story.find(id), actor:, now:, &rule)
  end
end
