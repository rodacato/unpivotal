require "rails_helper"
require "rake"

RSpec.describe "owner tasks" do
  before(:all) { Rails.application.load_tasks if Rake::Task.tasks.empty? }

  let(:owner) { Owner.create!(password: "una-clave-inventada") }

  def type_password(first, second)
    allow(IO.console).to receive(:getpass).and_return(first, second)
    Rake::Task["owner:password"].tap(&:reenable).invoke
  end

  before { allow(IO).to receive(:console).and_return(instance_double(IO, getpass: nil)) }

  it "ends every open session with one command" do
    2.times { owner.sessions.create! }

    expect { Rake::Task["owner:sign_out_everywhere"].tap(&:reenable).invoke }.to output(/cerradas: 2/).to_stdout
    expect(Session.count).to eq(0)
  end

  it "says that the agents can still enter when the sessions end" do
    AgentToken.issue(Agent.create!(handle: "claude", name: "Claude", tool: "Claude Code"), computer: "Laptop")

    expect { Rake::Task["owner:sign_out_everywhere"].tap(&:reenable).invoke }.to output(/abiertos 1 tokens .*agents:revoke_tokens/).to_stdout
  end

  it "changes the password, and ends the sessions and the GitHub account of before" do
    owner.sessions.create!
    owner.identities.create!(provider: "github", uid: "1234567")

    expect { type_password("una-clave-nueva-1", "una-clave-nueva-1") }.to output(/guardada/).to_stdout
    expect(owner.reload.authenticate("una-clave-nueva-1")).to be_truthy
    expect([ Session.count, Identity.count ]).to eq([ 0, 0 ])
  end

  it "keeps the old password when the new one is not repeated the same" do
    owner

    expect { type_password("una-clave-nueva-1", "una-clave-nueva-2") }
      .to raise_error(SystemExit).and output(/No se guardó/).to_stderr
    expect(owner.reload.authenticate("una-clave-inventada")).to be_truthy
  end

  it "changes nothing while GitHub is on, when a password would lock everybody out", :git_hub_login do
    owner.identities.create!(provider: "github", uid: "1234567")

    expect { type_password("una-clave-nueva-1", "una-clave-nueva-1") }
      .to raise_error(SystemExit).and output(/owner:github/).to_stderr
    expect(Identity.count).to eq(1)
  end

  describe "the account of GitHub" do
    def let_in(id)
      stub_const("ENV", ENV.to_h.merge("ID" => id))
      Rake::Task["owner:github"].tap(&:reenable).invoke
    end

    it "creates the owner in a new installation" do
      expect { let_in("1234567") }.to output(/1234567/).to_stdout

      expect(Owner.first.identities.pluck(:provider, :uid)).to eq([ %w[github 1234567] ])
    end

    it "replaces the one before, and ends its sessions" do
      owner.identities.create!(provider: "github", uid: "1234567")
      owner.sessions.create!

      expect { let_in("7654321") }.to output.to_stdout
      expect(Identity.pluck(:uid)).to eq([ "7654321" ])
      expect(Session.count).to eq(0)
    end

    it "refuses a name, which can change hands" do
      expect { let_in("octocat") }.to raise_error(SystemExit).and output(/Falta el número/).to_stderr
      expect(Identity.count).to eq(0)
    end
  end

  it "takes no empty password, and changes nothing" do
    owner.sessions.create!
    owner.identities.create!(provider: "github", uid: "1234567")

    expect { type_password("", "") }.to raise_error(SystemExit).and output(/No se guardó/).to_stderr
    expect([ Session.count, Identity.count ]).to eq([ 1, 1 ])
  end
end
