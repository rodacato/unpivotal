class TasksController < ApplicationController
  include Dry::Monads[:result]

  UseCases = Stories::UseCases

  def create
    answer UseCases::AddTasks.new.call(params[:story_id], text: params[:text].to_s, actor: Current.actor), emptied: "tasks-of-#{params[:story_id]}"
  end

  def check
    answer UseCases::CheckTask.new.call(params[:id], done: params[:done] == "1", actor: Current.actor)
  end

  def update
    case UseCases::CorrectTask.new.call(params[:id], body: params[:body].to_s, was: params[:was].to_s, actor: Current.actor)
    in Failure(reason: :changed_elsewhere) => failure then refuse failure.failure, add: { correcting: params[:version].to_s }
    in result then answer result, drop: [ "correcting" ]
    end
  end

  def destroy
    answer UseCases::RemoveTask.new.call(params[:id], actor: Current.actor)
  end
end
