# The file with the spaces that were named in the settings.
class ExportsController < ApplicationController
  def show
    spaces = Space.where(id: params[:espacios]).order(:id).to_a
    if spaces.empty?
      flash[:alert] = t("exports.no_space")
      return redirect_to settings_path, status: :see_other
    end

    response.headers["Cache-Control"] = "no-store"
    send_data JSON.pretty_generate(Export.new(spaces, now: Time.current).as_json),
              filename: "unpivotal-#{Date.current.iso8601}.json", type: :json
  end
end
