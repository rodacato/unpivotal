require "rails_helper"

RSpec.describe "The link to the pull request of a story", type: :request do
  let(:project) { create_project(repositories: [ "github.com/nube/cafeteria" ]) }
  let!(:story) { add_story(project, "Pagar con tarjeta") }
  let(:url) { "https://github.com/nube/cafeteria/pull/49" }

  def link_field = page.at_css("#pull-request-#{story.id}")

  def paste(text)
    get page_of(story)
    submit(link_field.ancestors("form").first, { _method: "patch", pull_request: text })
  end

  describe "on the page of the story" do
    before do
      create_owner
      log_in
    end

    it "is pasted, shown short and opened apart, and taken away with an empty field" do
      paste("  #{url} ")
      link = page.at_css(".pull-request-link")

      expect([ link.text, link["href"], link["target"], link["rel"] ]).to eq([ "PR #49", url, "_blank", "noopener noreferrer" ])
      expect(link_field["value"]).to eq(url)

      paste("")
      expect(notice).to include("ya no tiene link al PR")
      expect(page.at_css(".pull-request-link")).to be_nil
      expect(story.reload.pull_request).to be_nil
      expect(page.at_css(".history").text.squish).to include("Sin link al PR", "Link al PR: PR #49")
    end

    it "shows an address that is not a pull request without its scheme" do
      paste("https://gitea.nube.mx/cafeteria/commit/4f2a")

      expect(page.at_css(".pull-request-link").text).to eq("gitea.nube.mx/cafeteria/commit/4f2a")
    end

    it "refuses what is not an http or https address, and keeps the one it had" do
      paste(url)
      paste("javascript:alert(1)")

      expect(notice).to include("Pega el link completo, que empiece con https://")
      expect(story.reload.pull_request).to eq(url)
    end

    it "is in the box of the story open in its panel" do
      paste(url)
      get project_path(project, open: story.id)

      expect(page.at_css("#open-#{story.id} .story-facts .pull-request-link")&.text).to eq("PR #49")
    end

    it "shows nothing more than the empty field while the story has no link" do
      get page_of(story)

      expect(link_field["value"]).to be_nil
      expect(page.at_css(".pull-request-link")).to be_nil
    end

    it "is not offered to a release, which has a date instead" do
      release = add_story(project, "Abrir a clientes", type: "release", points: nil)
      get page_of(release)

      expect(page.at_css("#pull-request-#{release.id}")).to be_nil
    end
  end

  describe "through /mcp" do
    let(:claude) { create_agent(role: "implementation") }
    let(:token) { token_of(claude) }

    it "is saved by an agent that works stories, and its card and the history say it" do
      said = use("link_pull_request", token:, model: "modelo-inventado", project: project.name, story: story.number, url:)

      expect(said).to include(story: story.number, pull_request: url)
      expect(use("read_story", token:, project: project.name, story: story.number)).to include(pull_request: url)
      expect(story.events.last).to have_attributes(kind: "pull_request_linked", actor: "agent:claude")
    end

    it "says why it refused an address" do
      said = use("link_pull_request", token:, model: "modelo-inventado", project: project.name, story: story.number, url: "github.com/x/pull/1")

      expect(said).to include(refused: "not_a_web_address")
      expect(story.reload.pull_request).to be_nil
    end

    it "is not offered to a token that does not work stories" do
      tools = ask_mcp("tools/list", token: token_of(claude, can: %w[notes bugs]))

      expect(tools.to_s).not_to include("link_pull_request")
    end
  end
end
