require "rails_helper"
require "rake"

RSpec.describe "agents tasks" do
  before(:all) { Rails.application.load_tasks if Rake::Task.tasks.empty? }

  it "closes the app to every agent with one command" do
    texts = %w[claude codex].map do |handle|
      AgentToken.issue(Agent.create!(handle:, name: handle, tool: handle), computer: "Laptop").text
    end

    expect { Rake::Task["agents:revoke_tokens"].tap(&:reenable).invoke }.to output(/revocados: 2/).to_stdout
    expect(texts.map { |text| AgentToken.opened_by(text) }).to all(be_nil)
  end
end
