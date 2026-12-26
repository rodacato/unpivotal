require "rails_helper"

RSpec.describe "N3: history is never rewritten" do
  let!(:event) { take(add_story(create_project), "start").events.last }

  def run_sql(sql)
    ActiveRecord::Base.transaction(requires_new: true) { ActiveRecord::Base.connection.execute(sql) }
  end

  {
    "change" => "UPDATE events SET actor = 'agent'",
    "delete" => "DELETE FROM events",
    "truncate" => "TRUNCATE events CASCADE",
    "truncate with the rest" => "TRUNCATE spaces CASCADE"
  }.each do |what, sql|
    it "refuses to #{what} events in the database itself" do
      expect { run_sql(sql) }.to raise_error(ActiveRecord::StatementInvalid, /events are history/)
      expect(Event.find(event.id).actor).to eq("owner")
    end
  end

  describe "during a purge" do
    let!(:other) { take(add_story(create_project(name: "Huerto", space: "Personal")), "start").events.last }

    it "lets go only the history of the story that is purged" do
      purging = "SET LOCAL unpivotal.purged_story = '#{event.story_id}';"

      expect { run_sql("#{purging} DELETE FROM events WHERE story_id = #{other.story_id}") }.to raise_error(ActiveRecord::StatementInvalid, /events are history/)
      expect { run_sql("#{purging} UPDATE events SET actor = 'agent'") }.to raise_error(ActiveRecord::StatementInvalid, /UPDATE is refused/)
      expect { run_sql("#{purging} TRUNCATE events CASCADE") }.to raise_error(ActiveRecord::StatementInvalid, /TRUNCATE is refused/)
      expect { run_sql("#{purging} DELETE FROM events WHERE story_id = #{event.story_id}") }.to change(Event, :count).by(-2)
    end
  end

  it "refuses to delete a story that has history" do
    expect { run_sql("DELETE FROM stories") }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
