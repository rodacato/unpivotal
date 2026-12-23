# The language of the interface, for every page and for the agents.
class LocalesController < ApplicationController
  def update
    owner = Current.session.owner
    if owner.update(locale: params[:locale].to_s)
      I18n.with_locale(owner.locale) { flash[:said] = t("locales.changed") }
    else
      flash[:alert] = t("locales.unknown")
    end
    redirect_to settings_path, status: :see_other
  end
end
