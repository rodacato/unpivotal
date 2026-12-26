require "rails_helper"

RSpec.describe "A form that another site sends", type: :request do
  # /mcp takes a token and no cookie. /auth/github only answers that the login is off.
  OPEN_TO_OTHERS = %w[/mcp /auth/github].freeze

  let(:writes) do
    Rails.application.routes.routes.flat_map do |route|
      path = route.path.spec.to_s.delete_suffix("(.:format)").gsub(/:\w+/, "1")
      next [] if path.start_with?("/rails/") || OPEN_TO_OTHERS.include?(path)

      # A route for every verb has none written.
      verbs = route.verb.empty? ? %w[POST PATCH PUT DELETE] : route.verb.split("|") - [ "GET" ]
      verbs.map { |verb| [ verb.downcase.to_sym, path ] }
    end
  end

  it "changes nothing, whatever it is sent to, even with the owner logged in" do
    create_owner
    log_in

    let_in = with_forgery_protection do
      writes.reject do |verb, path|
        public_send(verb, path)
        response.status == 422 && response.body.include?("InvalidAuthenticityToken")
      end
    end

    expect(writes).to include([ :post, "/projects" ], [ :patch, "/stories/1/accept" ], [ :delete, "/session" ])
    expect(let_in).to be_empty
  end
end
