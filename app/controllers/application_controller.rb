class ApplicationController < ActionController::Base
  include Authentication

  ACTOR = Stories::Domain::Rules::OWNER

  allow_browser versions: :modern
  helper_method :project_list, :sidebar_folded?

  private

  def project_list
    @project_list ||= ProjectList.new
  end

  def sidebar_folded?
    Current.session.owner.sidebar_folded?
  end

  # Returns to the same view after a command, with what happened or why it was refused.
  def answer(result, drop: [])
    return refuse(result) if result.is_a?(Stories::Domain::Refusal)

    flash[:done] = result.id if result.is_a?(Event)
    redirect_to same_view(drop:), status: :see_other
  end

  def refuse(refusal, add: {})
    flash[:alert] = t("refusals.#{refusal.reason}")
    redirect_to same_view(add:), status: :see_other
  end

  def same_view(add: {}, drop: [])
    came_from = URI.parse(request.referer.to_s)
    return root_path unless came_from.host == request.host && came_from.path.match?(%r{\A/(?!/)})

    query = Rack::Utils.parse_query(came_from.query).except(*drop).merge(add.stringify_keys)
    [ came_from.path, query.to_query.presence ].compact.join("?")
  rescue URI::InvalidURIError
    root_path
  end
end
