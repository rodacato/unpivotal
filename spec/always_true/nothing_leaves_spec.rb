require "rails_helper"
require "net/http"

RSpec.describe "N1: nothing leaves the app on its own", type: :request do
  OUTSIDE_ADDRESS = %r{(?:https?:)?//(?!www\.w3\.org/)[a-z0-9.-]+\.[a-z]{2,}}i

  it "refuses the network to everything the suite runs" do
    expect { Net::HTTP.get(URI("https://example.com")) }.to raise_error(RefuseNetwork::Refused)
    expect { TCPSocket.new("example.com", 80) }.to raise_error(RefuseNetwork::Refused)
    expect { Socket.tcp("example.com", 443) }.to raise_error(RefuseNetwork::Refused)
    expect { UDPSocket.new.connect("example.com", 53) }.to raise_error(RefuseNetwork::Refused)
  end

  it "allows no source but the app itself on any page" do
    create_owner
    project = create_project
    story = add_story(project)
    add_story(project, "Idea", panel: "icebox")
    pages = [
      new_session_path, root_path, summary_path, settings_path, agent_path(Agent.create!(handle: "claude", name: "Claude", tool: "Claude Code")), search_path, project_path(project, searching: 1), new_project_path, edit_project_path(project), project_path(project), page_of(story),
      project_path(project, open: story.id, adding: "icebox")
    ]
    log_in

    pages.each do |page|
      get page
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to match(/<[^>]+\sstyle=/), "#{page} has a style that the policy blocks"
      policy = response.headers["content-security-policy"]
      sources = policy.split(";").flat_map { |directive| directive.split.drop(1) }.uniq

      expect(policy).to include("default-src 'none'")
      expect(sources).to all(match(/\A'(?:self|none|nonce-[^']+)'\z/))
      # The page of an agent says the address of this installation, to connect it.
      expect(response.body.gsub(mcp_url, "")).not_to match(OUTSIDE_ADDRESS)
    end
  end

  it "lets a form go to GitHub only from the login, and only when that login is on", :git_hub_login do
    create_owner.identities.create!(provider: "github", uid: "1234567")
    get new_session_path
    policy = response.headers["content-security-policy"]

    expect(policy.scan(OUTSIDE_ADDRESS)).to eq([ "https://github.com" ])
    expect(policy).to match(%r{form-action 'self' https://github\.com(;|$)})
    expect(response.body).not_to match(OUTSIDE_ADDRESS)
    get auth_failure_path
    expect(response.headers["content-security-policy"]).not_to match(OUTSIDE_ADDRESS)
  end

  it "names no outside address in its styles, scripts or static pages" do
    files = Rails.root.glob("{app/assets/stylesheets,app/javascript,public}/**/*.{css,js,html,svg}")

    expect(files).not_to be_empty
    files.each { |file| expect(file.read).not_to match(OUTSIDE_ADDRESS), "#{file} names an outside address" }
  end

  it "serves every script from the app" do
    targets = JSON.parse(Rails.application.importmap.to_json(resolver: ApplicationController.helpers))["imports"].values

    expect(targets).not_to be_empty
    expect(targets).to all(start_with("/assets/"))
  end

  it "recognises an outside address when there is one" do
    expect('<script src="https://cdn.example.com/a.js">').to match(OUTSIDE_ADDRESS)
    expect('<img src="//example.com/a.png">').to match(OUTSIDE_ADDRESS)
  end
end
