require "rails_helper"

RSpec.describe "N3: history is never rewritten" do
  let!(:event) { take(add_story(create_project), "start").events.last }

  def run_sql(sql)
    ActiveRecord::Base.transaction(requires_new: true) { ActiveRecord::Base.connection.execute(sql) }
  end

  {
    "change" => "UPDATE events SET actor = 'agent'",
    "delete" => "DELETE FROM events",
    "truncate" => "TRUNCATE events",
    "truncate with the rest" => "TRUNCATE spaces CASCADE"
  }.each do |what, sql|
    it "refuses to #{what} events in the database itself" do
      expect { run_sql(sql) }.to raise_error(ActiveRecord::StatementInvalid, /events are history/)
      expect(Event.find(event.id).actor).to eq("owner")
    end
  end

  it "refuses to delete a story that has history" do
    expect { run_sql("DELETE FROM stories") }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
