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

  it "changes the password and ends the sessions opened with the old one" do
    owner.sessions.create!

    expect { type_password("una-clave-nueva-1", "una-clave-nueva-1") }.to output(/guardada/).to_stdout
    expect(owner.reload.authenticate("una-clave-nueva-1")).to be_truthy
    expect(Session.count).to eq(0)
  end

  it "keeps the old password when the new one is not repeated the same" do
    owner

    expect { type_password("una-clave-nueva-1", "una-clave-nueva-2") }
      .to raise_error(SystemExit).and output(/No se guardó/).to_stderr
    expect(owner.reload.authenticate("una-clave-inventada")).to be_truthy
  end
end
