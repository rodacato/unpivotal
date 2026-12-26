# The title or the description that an edit replaced. It hangs from the event of that edit, which names the field.
class ReplacedText < ApplicationRecord
  belongs_to :story
  belongs_to :event

  self.filter_attributes += [ :body ]
end
