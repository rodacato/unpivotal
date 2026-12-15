# Weeks that the owner does not work, for every project at once.
class WeeksOffController < ApplicationController
  YEARS = 2000..2100

  def create
    day = day_given
    if day
      week = WeekOff.find_or_create_by!(starts_on: Iteration.monday_of(day))
      flash[:said] = t("weeks_off.added", week: monday(week))
    else
      flash[:alert] = t("weeks_off.no_day")
    end
    redirect_to settings_path, status: :see_other
  end

  def destroy
    week = WeekOff.find(params[:id])
    week.destroy!
    flash[:said] = t("weeks_off.removed", week: monday(week))
    redirect_to settings_path, status: :see_other
  end

  private

  # Nil when it is not a date, or one far outside any plan.
  def day_given
    day = Date.iso8601(params[:day].to_s)
    day if YEARS.cover?(day.year)
  rescue Date::Error
    nil
  end

  def monday(week) = l(week.starts_on, format: "%-d %b %Y")
end
