class SidebarsController < ApplicationController
  def update
    Current.session.owner.update!(sidebar_folded: params[:folded] == "true")
    redirect_to same_view, status: :see_other
  end
end
