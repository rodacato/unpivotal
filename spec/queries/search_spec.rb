require "rails_helper"

RSpec.describe Search do
  it "says that it was cut only when a story was left out" do
    stub_const("Search::MOST", 2)
    project = create_project
    cut = 3.times.map do |index|
      add_story(project, "Café #{index}")
      described_class.new("café", within: project.stories).then { |search| [ search.stories.size, search.cut? ] }
    end

    expect(cut).to eq([ [ 1, false ], [ 2, false ], [ 2, true ] ])
  end
end
