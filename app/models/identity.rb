# An account of another service that opens this installation.
class Identity < ApplicationRecord
  GIT_HUB = "github"

  belongs_to :owner
end
