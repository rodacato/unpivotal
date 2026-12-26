# How often the board of a project brings what changed, on every computer of the owner.
class RefreshesController < ApplicationController
  def update
    if Current.session.owner.update(refresh_every: params[:every])
      flash[:said] = t("refreshes.changed")
    else
      flash[:alert] = t("refreshes.unknown")
    end
    redirect_to settings_path, status: :see_other
  end
end
