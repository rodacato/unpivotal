require "rails_helper"

RSpec.describe "Only commands write stories" do
  let(:insert) { 'INSERT INTO "stories" ("title") VALUES ($1)' }

  it "notices a write that comes from another place of the app" do
    expect { OnlyCommandsWriteStories.check(insert, [ "/x/app/controllers/planted.rb" ]) }.to raise_error(OnlyCommandsWriteStories::Broken)
    expect { OnlyCommandsWriteStories.check(insert, [ "/x/app/modules/stories/use_cases/planted.rb" ]) }.to raise_error(OnlyCommandsWriteStories::Broken)
  end

  it "lets commands write, and anyone read" do
    from_a_command = [ "/x/app/commands/create_story.rb", "/x/app/controllers/stories_controller.rb" ]

    expect { OnlyCommandsWriteStories.check(insert, from_a_command) }.not_to raise_error
    expect { OnlyCommandsWriteStories.check('SELECT * FROM "stories"', [ "/x/app/models/story.rb" ]) }.not_to raise_error
  end

  it "is listening to the real database" do
    story = add_story(create_project)
    planted = Module.new
    planted.module_eval("def self.write(story) = story.update!(title: 'Otra')", "/x/app/controllers/planted.rb")

    expect { planted.write(story) }.to raise_error(/outside the commands and the adapters/)
  end
end
