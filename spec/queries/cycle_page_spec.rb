require "rails_helper"

RSpec.describe CyclePage do
  it "leaves out the stories of an archived project, with every space or with one" do
    garden = create_project(name: "Huerto")
    shown = take(add_story(create_project, "Pagar con tarjeta"), "start", "finish", "deliver")
    take(add_story(garden, "Regar"), "start", "finish", "deliver")
    garden.archive

    [ nil, garden.space ].each do |space|
      page = described_class.new(space:, project: nil, today: BoardHelper::THURSDAY.to_date)
      expect(page.slowest.map(&:story)).to eq([ shown ])
    end
  end
end
