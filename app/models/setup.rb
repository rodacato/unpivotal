# The first time an installation is opened, when nobody can enter it yet. Whoever can run a command on the server has the
# code. Without it, the first visitor from the internet would keep the app.
module Setup
  module_function

  def pending?
    Rails.configuration.x.git_hub_login ? Identity.none? : Owner.none?
  end

  # Always the same in one installation, so there is nothing to save. It is never logged: Kamal shows the log of a start
  # that fails, and the log of a deploy can be public.
  def code
    Rails.application.key_generator.generate_key("first setup", 10).unpack1("H*").scan(/.{5}/).join("-")
  end

  def code?(text)
    ActiveSupport::SecurityUtils.secure_compare(text.downcase.delete("^0-9a-f"), code.delete("-"))
  end
end
