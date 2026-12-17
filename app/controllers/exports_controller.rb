# The file with the spaces that were named in the settings. It changes nothing, but it is not a GET: a link on another
# page could make the browser save it.
class ExportsController < ApplicationController
  def create
    spaces = Space.where(id: params[:space_ids]).order(:id).to_a
    if spaces.empty?
      flash[:alert] = t("exports.no_space")
      return redirect_to settings_path, status: :see_other
    end

    file = ExportArchive.new(Export.new(spaces, now: Time.current)).file
    response.headers["Cache-Control"] = "no-store"
    response.headers["Content-Type"] = "application/x-tar"
    response.headers["Content-Length"] = file.size.to_s
    response.headers["Content-Disposition"] = ActionDispatch::Http::ContentDisposition.format(disposition: "attachment",
                                                                                               filename: "unpivotal-#{Date.current.iso8601}.tar")
    self.response_body = ExportArchive.chunks(file)
  end
end
