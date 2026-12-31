# The mark of a project as an image: its logo, or its letters on its color.
class ProjectMarksController < ApplicationController
  # A logo is shown as it is and nothing in it runs, as the images of a story.
  content_security_policy do |policy|
    policy.default_src :none
    policy.sandbox
  end

  # The address carries the version of what it shows, so the browser keeps it and a change is another address. It is kept only
  # when what is sent is that version: a page from before a change asks for one that is gone.
  def show
    project = Project.find(params[:project_id])
    logo = project.logo
    version = logo ? logo.version : helpers.letters_version(project)
    response.headers["Cache-Control"] = params[:v] == version ? "private, max-age=#{1.week.to_i}" : "private, no-store"
    return render body: helpers.letters_mark(project, alone: true), content_type: "image/svg+xml" unless logo

    send_data logo.data, type: logo.content_type, disposition: "inline", filename: File.basename(logo.path)
  end
end
