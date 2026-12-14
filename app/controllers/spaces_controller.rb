class SpacesController < ApplicationController
  def create
    save Space.new, said: "spaces.created"
  end

  def update
    save Space.find(params[:id]), said: "spaces.renamed"
  end

  private

  # A name that is refused comes back in its own field, to correct it.
  def save(space, said:)
    if space.update(name: params[:name].to_s)
      flash[:said] = t(said, name: space.name)
      redirect_to settings_path, status: :see_other
    else
      @refused = space
      @spaces = Space.in_order
      render "settings/show", status: :unprocessable_content
    end
  end
end
