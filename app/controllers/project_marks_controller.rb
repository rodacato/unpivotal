# The mark of a project: its logo, or its letters on its color.
class ProjectMarksController < ApplicationController
  before_action { @project = Project.find(params[:project_id]) }

  # A logo is shown as it is and nothing in it runs, as the images of a story.
  content_security_policy(only: :show) do |policy|
    policy.default_src :none
    policy.sandbox
  end

  # The address carries the version of what it shows, so the browser keeps it and a change is another address. A page from
  # before a change asks for a version that is gone, and what it receives must not be kept under that name.
  def show
    response.headers["Cache-Control"] = params[:v] == helpers.mark_version(@project) ? "private, max-age=#{1.week.to_i}" : "private, no-store"
    if (logo = @project.logo)
      send_data logo.data, type: logo.content_type, disposition: "inline", filename: File.basename(logo.path)
    else
      render body: helpers.letters_mark(@project, alone: true), content_type: "image/svg+xml"
    end
  end

  def update
    if @project.update(params.expect(project: %i[mark_letters mark_color]))
      flash[:said] = t("project_marks.saved")
      redirect_to edit_project_path(@project), status: :see_other
    else
      render "projects/edit", status: :unprocessable_content
    end
  end
end
