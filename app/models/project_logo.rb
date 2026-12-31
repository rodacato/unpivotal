class ProjectLogo < ApplicationRecord
  # It is drawn at 24 px, many at once, and the app does not make it smaller.
  LARGEST = 1.megabyte
  # The smallest is twice the largest size at which it is drawn, so it stays sharp.
  SIDES = 128..1024
  ENDINGS = { "image/png" => "png", "image/webp" => "webp" }.freeze

  belongs_to :project

  # Its bytes are read only to serve or export it.
  scope :without_data, -> { select(column_names - [ "data" ]) }

  self.filter_attributes += [ :data ]

  # It changes with its bytes.
  def self.version_of(data) = Digest::SHA256.hexdigest(data).first(12)
  def version = self.class.version_of(data)

  # What is wrong with these bytes as a logo, or nil. The kind comes from them, never from what the browser says.
  def self.problem_with(data)
    return :empty if data.empty?
    return :too_big if data.bytesize > LARGEST

    return :unknown_kind unless ENDINGS.key?(kind_of(data))

    width, height = ImageSize.of(data.byteslice(0, ImageSize::HEAD).b)
    return :unknown_kind unless width && height
    return :not_square unless width == height

    :wrong_side unless SIDES.cover?(width)
  end

  def self.kind_of(data) = Stories::Domain::Images.kind(data.byteslice(0, 12).b)

  # Where an export keeps its bytes.
  def path = "logos/#{id}.#{ENDINGS.fetch(content_type)}"
end
