# The page chooses the spaces. The same address with .json is the file, with only the spaces that were named.
class ExportsController < ApplicationController
  def show
    @spaces = Space.order(:id)
    respond_to do |format|
      format.html
      format.json { download }
    end
  end

  private

  def download
    chosen = @spaces.where(id: params[:espacios]).to_a
    if chosen.empty?
      flash[:alert] = t("exports.no_space")
      return redirect_to export_path, status: :see_other
    end

    response.headers["Cache-Control"] = "no-store"
    send_data JSON.pretty_generate(Export.new(chosen, now: Time.current).as_json),
              filename: "unpivotal-#{Date.current.iso8601}.json", type: :json
  end
end
