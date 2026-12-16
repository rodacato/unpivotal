class LabelsController < ApplicationController
  UseCases = Stories::UseCases

  def create
    answer UseCases::AddLabel.new.call(params[:story_id], text: params[:name].to_s, actor: Current.actor), emptied: "label-add-#{params[:story_id]}"
  end

  def destroy
    answer UseCases::RemoveLabel.new.call(params[:story_id], text: params[:name].to_s, actor: Current.actor)
  end
end
