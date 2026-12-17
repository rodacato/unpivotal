# The images of a story, which only a logged-in session reads: there is no public address for one.
class ImagesController < ApplicationController
  UseCases = Stories::UseCases
  Images = Stories::Domain::Images
  Refusal = Stories::Domain::Refusal

  # An image is shown as it is and nothing in it runs, even if a browser took it for something else.
  content_security_policy(only: :show) do |policy|
    policy.default_src :none
    policy.sandbox
  end

  # Several can arrive at once, dropped or chosen together. Each is its own change, and all are checked before any is saved,
  # so one refused leaves the story as it was.
  def create
    files = Array(params[:images]).select { |file| file.respond_to?(:read) }
    return refuse(Refusal.new(:image_missing)) if files.empty?

    images = files.map { |file| image_of(file) }
    refused = images.find { |image| image.is_a?(Refusal) }
    return refuse(refused) if refused

    results = images.map { |image| UseCases::AddImage.new.call(params[:story_id].to_i, filename: image.filename, data: image.data, actor: Current.actor) }
    answer(results.find(&:failure?) || results.last)
  end

  def show
    image = Image.find(params[:id])
    response.headers["Cache-Control"] = "private, no-store"
    # Rails logs the name that it sends, so the owner's own name for it stays out.
    send_data image.data, type: image.content_type, disposition: "inline", filename: "imagen-#{File.basename(image.path)}"
  end

  def destroy
    answer UseCases::RemoveImage.new.call(params[:id].to_i, actor: Current.actor)
  end

  private

  # The size is read from the file on disk before its bytes enter memory.
  def image_of(file)
    return Refusal.new(:image_too_big) if file.size > Images::LARGEST

    Images.image(filename: file.original_filename.to_s, data: file.read.b)
  end
end
