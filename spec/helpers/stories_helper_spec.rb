require "rails_helper"

RSpec.describe StoriesHelper, type: :helper do
  def bars(points) = Nokogiri::HTML5.fragment(helper.points_glyph(points)).css("rect").size

  it "draws one bar more for each step of the scale" do
    expect([ 0, 1, 2, 3, 5, 8 ].map { |points| bars(points) }).to eq([ 0, 1, 2, 3, 4, 5 ])
  end

  it "draws an estimate off the scale with the bars of the step below it, instead of failing the page" do
    expect([ 4, 13 ].map { |points| bars(points) }).to eq([ 3, 5 ])
  end
end
