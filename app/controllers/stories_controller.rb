class StoriesController < ApplicationController
  include Dry::Monads[:result]

  include ReadsBlockers

  UseCases = Stories::UseCases

  before_action :set_story, only: :show

  # A number the story left in a project leads to where it is now, by a redirect no browser keeps: an undo moves it
  # back. A number that no story of the project has, nor left, answers as a story that does not exist.
  def show
    return redirect_to(moved_to) unless @story

    @project = @story.project
    session[:project_id] = @project.id
    @board = Board.new(@project, today: Date.current)
    @state = BoardState.from(params)
  end

  def by_id
    redirect_to page_of(Story.find(id))
  end

  def create
    return answer(add_story_in_epic(params[:epic_id].to_i), emptied: "epic-add-#{params[:epic_id].to_i}") if params[:epic_id].present?

    blocker = params[:blocker].to_s
    return answer(add_story, emptied: "add-#{params[:panel]}") if Stories::Domain::Texts.blank?(blocker)

    project = Project.find(params[:project_id])
    read = read_blocker(project, blocker)
    return refuse(read.refusal, words: read.words) if read.refusal

    answer add_blocked_story(project, read, blocker), emptied: "add-#{params[:panel]}", words: read.words
  end

  # Saves one text while the owner writes. The page stays as it is.
  def update
    case UseCases::EditText.new.call(id, field: params[:field].to_s, text: params[:text].to_s, was: params[:was].to_s, actor: Current.actor)
    in Success(edit) then render json: { text: edit.text, html: (helpers.markdown(edit.text) if params[:field] == "description") }.compact
    in Failure(refusal) then render json: { message: t("refusals.#{refusal.reason}") }, status: :unprocessable_content
    end
  end

  def start
    answer UseCases::Start.new.call(id, actor: Current.actor)
  end

  # With open tasks, the same screen asks once which ones are left (rule 8).
  def finish
    case UseCases::Finish.new.call(id, actor: Current.actor, despite_open_tasks: params[:despite_open_tasks] == "1")
    in Failure(reason: :tasks_open) then redirect_to asking_to_finish, status: :see_other
    in result then answer result, drop: [ "finishing" ]
    end
  end

  def deliver
    answer UseCases::Deliver.new.call(id, actor: Current.actor)
  end

  def accept
    answer UseCases::Accept.new.call(id, actor: Current.actor)
  end

  def reject
    answer UseCases::Reject.new.call(id, reason: params[:reason].to_s, actor: Current.actor), drop: [ "rejecting" ]
  end

  def estimate
    answer telling_what_moved { UseCases::Estimate.new.call(id, points:, actor: Current.actor) }
  end

  def type
    case UseCases::ChangeType.new.call(id, type: params[:type].to_s, points:, actor: Current.actor)
    in Failure(reason: :needs_estimate) => failure then refuse failure.failure, add: { choosing_points: id }
    in result then answer result, drop: [ "choosing_points" ]
    end
  end

  # An empty field takes the date away. A date the browser cannot send is refused like any other.
  def release_date
    text = params[:release_on].to_s
    on = text.empty? ? nil : readable_date(text)
    return refuse(Stories::Domain::Refusal.new(:unreadable_date)) if on == false

    answer UseCases::DateRelease.new.call(id, on:, actor: Current.actor)
  end

  def pull_request
    answer UseCases::LinkPullRequest.new.call(id, url: params[:pull_request], actor: Current.actor)
  end

  def move
    place = { "top" => :top, "end" => :end }.fetch(params[:place]) { params[:place].to_i }
    answer telling_what_moved { UseCases::Move.new.call(id, to: params[:list].to_s, place:, points:, actor: Current.actor) }
  end

  # The rule checks the space of the project, so a number written in the form reaches no other space.
  def project
    answer UseCases::ChangeProject.new.call(id, project_id: params[:project_id].to_i, actor: Current.actor)
  end

  # An empty choice takes the story out of its epic. The rule checks that the epic is of the story's project.
  def epic
    answer UseCases::ChangeEpic.new.call(id, epic_id: params[:epic_id].presence&.to_i, actor: Current.actor)
  end

  def archive
    answer UseCases::Archive.new.call(id, actor: Current.actor)
  end

  def restore
    answer UseCases::Restore.new.call(id, actor: Current.actor)
  end

  private

  def id
    params[:id]
  end

  def set_story
    @story = Project.find(params[:project_id]).stories.find_by(number: params[:number])
  end

  def moved_to
    left = StoryAlias.find_by!(project_id: params[:project_id], number: params[:number])
    page_of(left.story)
  end

  # A change made from the page of a story that just moved comes back through here, so its notice and Deshacer wait.
  # The query goes on as text: as options of the route, script_name or anchor would rewrite the address itself.
  def page_of(story)
    flash.keep
    [ helpers.story_page_path(story), request.query_string.presence ].compact.join("?")
  end

  def points
    Integer(params[:points], exception: false)
  end

  # Without the screen it came from, the story's own page asks, so the question is never lost.
  def asking_to_finish
    back = same_view(add: { finishing: id })
    back == root_path ? helpers.story_page_path(Story.find(id), finishing: id) : back
  end

  # Runs a change of the plan, and keeps for the next screen which stories it took to another week (rules 14 and 16).
  def telling_what_moved
    story = Story.find(id)
    before = Board.new(story.project, today: Date.current).offsets
    result = yield
    flash[:shifted] = WhatMoved.new(story.reload, before:, board: Board.new(story.project, today: Date.current)).to_flash if result.success?
    result
  end

  # The date, or false when it is not one, or so far away that no plan reaches it.
  def readable_date(text)
    date = Date.iso8601(text)
    date.year.between?(2000, 2100) && date
  rescue Date::Error
    false
  end

  def add_story
    UseCases::Create.new.call(
      params[:project_id], title: params[:title].to_s, type: params[:type].to_s, panel: params[:panel].to_s, points:,
      description: params[:description].to_s, actor: Current.actor
    )
  end

  # The story enters its panel and then the epic, two lines of its history. A refused epic leaves no story behind, and
  # the notice offers Deshacer for the epic, as the data line does.
  def add_story_in_epic(epic_id)
    outcome = nil
    ActiveRecord::Base.transaction do
      outcome = added = add_story
      next if added.failure?

      outcome = UseCases::ChangeEpic.new.call(added.value!.story_id, epic_id:, actor: Current.actor)
      raise ActiveRecord::Rollback if outcome.failure?
    end
    outcome
  end

  # The story and its blocker are saved together or not at all, so a refused blocker leaves no story behind. A story blocker
  # locks every project of the space first, in the order of their ids, as blocking alone does.
  def add_blocked_story(project, read, text)
    outcome = nil
    ActiveRecord::Base.transaction do
      Project.where(space_id: project.space_id).order(:id).lock.load if read.blocking
      outcome = added = add_story
      next if added.failure?

      outcome = blocked = block_with(added.value!.story_id, read, text)
      blocked.failure? ? raise(ActiveRecord::Rollback) : outcome = added
    end
    outcome
  end
end
