class ApplicationController < ActionController::Base
  include Authentication

  ACTOR = Stories::Domain::Rules::OWNER
  # Asking for what a story already has is not a mistake to explain.
  NOTHING_CHANGED = %i[already_so already_there].freeze

  allow_browser versions: :modern
  helper_method :project_list, :sidebar_folded?

  private

  def project_list
    @project_list ||= ProjectList.new
  end

  def sidebar_folded?
    Current.session.owner.sidebar_folded?
  end

  # Returns to the same view after a use case, with what happened or why it was refused. emptied is the form that starts
  # again when its text was saved.
  def answer(result, drop: [], emptied: nil)
    return redirect_to(same_view(drop:), status: :see_other) if result.failure? && NOTHING_CHANGED.include?(result.failure.reason)
    return refuse(result.failure) if result.failure?

    flash[:done] = result.value!&.id
    flash[:emptied] = emptied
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
