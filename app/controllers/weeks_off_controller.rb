# Weeks that the owner does not work, for every project at once.
class WeeksOffController < ApplicationController
  def create
    day = Date.iso8601(params[:day].to_s)
    week = WeekOff.find_or_create_by!(starts_on: Iteration.monday_of(day))
    flash[:said] = t("weeks_off.added", week: monday(week))
  rescue Date::Error
    flash[:alert] = t("weeks_off.no_day")
  ensure
    redirect_to settings_path, status: :see_other
  end

  def destroy
    week = WeekOff.find(params[:id])
    week.destroy!
    flash[:said] = t("weeks_off.removed", week: monday(week))
    redirect_to settings_path, status: :see_other
  end

  private

  def monday(week) = l(week.starts_on, format: "%-d %b %Y")
end
