# The first time an installation is opened, when nobody can enter it yet. Whoever can run a command on the server has the
# code. Without it, the first visitor from the internet would keep the app.
module Setup
  module_function

  def pending?
    Rails.configuration.x.git_hub_login ? Identity.none? : Owner.none?
  end

  # There is nothing to save, and a code that was seen once is of no use later: it changes with the password, and setting
  # one is the only way to open the setup again. It is never logged: Kamal shows the log of a start that fails, and the
  # log of a deploy can be public.
  def code
    Rails.application.key_generator.generate_key("first setup #{Owner.pick(:password_digest)}", 10).unpack1("H*").scan(/.{5}/).join("-")
  end

  def code?(text)
    ActiveSupport::SecurityUtils.secure_compare(text.downcase.delete("^0-9a-f"), code.delete("-"))
  end

  # The first to finish stays, also when two finish at once: the database refuses the second, and this returns nil.
  def finish_with_password(**password)
    first_only { Owner.create(password) }
  end

  def finish_with_git_hub(uid)
    first_only do
      owner = Owner.first || Owner.create!(password: Owner.password_nobody_knows)
      owner.identities.create!(provider: Identity::GIT_HUB, uid:)
      owner.sessions.delete_all
      owner
    end
  end

  def first_only(&)
    Owner.transaction(requires_new: true, &)
  rescue ActiveRecord::RecordNotUnique
    nil
  end
  private_class_method :first_only
end
