# The address of a repository, written one way only, so the same one by SSH and by HTTPS is the same.
module Repository
  # A host, and at least who owns it and its name. A space comes escaped, as in my%20project.
  FORMAT = %r{\A[a-z0-9.-]+(/(?:[a-z0-9._-]|%\h{2})+){2,}\z}

  # What follows the colon is a port in ssh://host:22/owner, and already the owner in git@host:owner.
  PORT = [ %r{\A([^/:]+):\d+}, '\1' ].freeze
  START_OF_PATH = [ %r{\A([^/:]+):/*}, '\1/' ].freeze

  module_function

  # "git@github.com:Owner/repo.git" and "https://github.com/owner/repo/" are both "github.com/owner/repo".
  # Writing it again gives the same address, because the model normalizes what a tool already did. Nothing for a text
  # that is not one, so that no project is offered with it.
  def address(text)
    without_scheme = text.strip.downcase.sub(%r{\A[a-z+]+://}, "")
    has_scheme = without_scheme != text.strip.downcase
    address = without_scheme.sub(%r{\A[^/@]+@}, "")
                            .sub(*(has_scheme ? PORT : START_OF_PATH))
                            .sub(%r{(?:/|\.git)+\z}, "")
    address if address.match?(FORMAT)
  end
end
