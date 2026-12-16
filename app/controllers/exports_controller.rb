# The file with the spaces that were named in the settings. It changes nothing, but it is not a GET: a link on another
# page could make the browser save it.
class ExportsController < ApplicationController
  def create
    spaces = Space.where(id: params[:space_ids]).order(:id).to_a
    if spaces.empty?
      flash[:alert] = t("exports.no_space")
      return redirect_to settings_path, status: :see_other
    end

    response.headers["Cache-Control"] = "no-store"
    send_data JSON.pretty_generate(Export.new(spaces, now: Time.current).as_json),
              filename: "unpivotal-#{Date.current.iso8601}.json", type: :json
  end
end
