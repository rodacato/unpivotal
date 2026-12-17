class Image < ApplicationRecord
  belongs_to :story

  # Up to 10 MB each: the bytes are read only to serve or export one image, never to list them.
  scope :without_data, -> { select(column_names - [ "data" ]) }
  scope :in_order, -> { order(:created_at, :id) }

  self.filter_attributes += [ :data ]

  # Where an export keeps its bytes, which ends as its kind does.
  def path
    "images/#{id}.#{{ "image/png" => "png", "image/jpeg" => "jpg", "image/gif" => "gif", "image/webp" => "webp" }.fetch(content_type)}"
  end
end
