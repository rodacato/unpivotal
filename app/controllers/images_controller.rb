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

  # Several can arrive at once, dropped or chosen together. Each is its own change; one refused stops the rest.
  def create
    files = Array(params[:images]).select { |file| file.respond_to?(:read) }
    return refuse(Refusal.new(:image_missing)) if files.empty?

    results = files.map { |file| add(file) }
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
  def add(file)
    return Dry::Monads::Failure(Refusal.new(:image_too_big)) if file.size > Images::LARGEST

    UseCases::AddImage.new.call(params[:story_id].to_i, filename: file.original_filename.to_s, data: file.read.b, actor: Current.actor)
  end
end
