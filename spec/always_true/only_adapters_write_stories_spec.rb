require "rails_helper"

RSpec.describe "Only adapters write stories" do
  let(:insert) { 'INSERT INTO "stories" ("title") VALUES ($1)' }

  it "notices a write that comes from another place of the app" do
    expect { OnlyAdaptersWriteStories.check(insert, [ "/x/app/controllers/planted.rb" ]) }.to raise_error(OnlyAdaptersWriteStories::Broken)
    expect { OnlyAdaptersWriteStories.check(insert, [ "/x/app/modules/stories/use_cases/planted.rb" ]) }.to raise_error(OnlyAdaptersWriteStories::Broken)
  end

  it "lets an adapter write, and anyone read" do
    from_an_adapter = [ "/x/app/modules/stories/adapters/database.rb", "/x/app/controllers/stories_controller.rb" ]

    expect { OnlyAdaptersWriteStories.check(insert, from_an_adapter) }.not_to raise_error
    expect { OnlyAdaptersWriteStories.check('SELECT * FROM "stories"', [ "/x/app/models/story.rb" ]) }.not_to raise_error
  end

  it "is listening to the real database" do
    story = add_story(create_project)
    planted = Module.new
    planted.module_eval("def self.write(story) = story.update!(title: 'Otra')", "/x/app/controllers/planted.rb")

    expect { planted.write(story) }.to raise_error(/outside the adapters/)
  end
end
