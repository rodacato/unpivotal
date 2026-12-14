# What is of the whole account and not of one project.
class SettingsController < ApplicationController
  def show
    @spaces = Space.order(:id)
  end
end
