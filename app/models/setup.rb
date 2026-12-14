# The first time an installation is opened, when it has no owner yet. Whoever finishes it first keeps the app.
module Setup
  module_function

  def pending? = Owner.none?

  def finish_with_password(**password)
    first_only { Owner.create(password) }
  end

  def finish_with_git_hub(uid)
    first_only { Owner.create_without_password!.let_in_from_git_hub(uid) }
  end

  # When two finish at once, the database refuses the second, and this returns nil.
  def first_only(&)
    Owner.transaction(requires_new: true, &)
  rescue ActiveRecord::RecordNotUnique
    nil
  end
  private_class_method :first_only
end
