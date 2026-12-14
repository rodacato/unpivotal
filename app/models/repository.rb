# The address of a repository, written one way only, so the same one by SSH and by HTTPS is the same.
module Repository
  # A host, and at least who owns it and its name.
  FORMAT = %r{\A[a-z0-9.-]+(/[a-z0-9._-]+){2,}\z}

  module_function

  # "git@github.com:Owner/repo.git" and "https://github.com/owner/repo/" are both "github.com/owner/repo".
  def address(text)
    text.strip.downcase
        .sub(%r{\A[a-z+]+://}, "")
        .sub(%r{\A[^/@]+@}, "")
        .sub(%r{\A([^/:]+):(?:\d+/)?/*}, '\1/')
        .sub(%r{/+\z}, "").delete_suffix(".git").presence
  end
end
