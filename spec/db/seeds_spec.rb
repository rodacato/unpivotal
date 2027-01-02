require "rails_helper"

RSpec.describe "db/seeds.rb outside development" do
  def seed(demo_data)
    before = ENV["DEMO_DATA"]
    ENV["DEMO_DATA"] = demo_data
    load Rails.root.join("db/seeds.rb")
  ensure
    ENV["DEMO_DATA"] = before
  end

  it "leaves a new installation empty unless it is asked for demo data" do
    seed("")
    expect([ Owner.count, Project.count ]).to eq([ 0, 0 ])
  end

  it "fills a new installation that asks for demo data" do
    seed("1")
    expect(Owner.count).to eq(1)
    expect(Story.count).to be_positive
  end

  it "leaves nothing behind when it is cut short, so it can run again" do
    allow(Stories::UseCases::EditText).to receive(:new).and_raise("cut short")
    expect { seed("1") }.to raise_error("cut short")
    expect([ Owner.count, Project.count ]).to eq([ 0, 0 ])
  end

  it "adds nothing to an installation that has an owner" do
    Owner.create!(password: "una-que-ya-existe")
    seed("1")
    expect(Project.count).to eq(0)
  end
end
