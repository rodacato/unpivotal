class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception

  include InterfaceLanguage
  include Authentication

  # Asking for what a story already has is not a mistake. Only a form with something written says it, and starts again.
  NOTHING_CHANGED = %i[already_so already_there].freeze

  allow_browser versions: :modern
  helper_method :project_list, :sidebar_folded?, :last_project

  private

  # The space that the address names, or nil for all. One that is gone is not all of them.
  def chosen_space
    Space.find(params[:space_id].to_s) if params[:space_id].present?
  end

  def project_list
    @project_list ||= ProjectList.new
  end

  # The project that the owner was in, so My work always has a way back to it.
  def last_project
    @last_project ||= Project.active.find_by(id: session[:project_id])
  end

  def sidebar_folded?
    Current.session.owner.sidebar_folded?
  end

  # Returns to the same view after a use case, with what happened or why it was refused. emptied is the form that starts
  # again when its text was saved. words fill the sentence of a refusal.
  def answer(result, drop: [], emptied: nil, words: {})
    return refuse(result.failure, words:) if result.failure? && !NOTHING_CHANGED.include?(result.failure.reason)

    event = result.value_or(nil)
    flash[:done] = event&.id
    flash[:said] = t("refusals.already_so") if event.nil? && emptied
    flash[:emptied] = emptied
    redirect_to same_view(drop:), status: :see_other
  end

  def refuse(refusal, add: {}, words: {})
    flash[:alert] = t("refusals.#{refusal.reason}", **words)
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
