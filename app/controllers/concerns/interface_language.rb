# The app has one owner, so every request speaks the language they chose: also the login page and the agents.
module InterfaceLanguage
  extend ActiveSupport::Concern

  included do
    around_action :speak_the_owner_language
  end

  private

  def speak_the_owner_language(&)
    I18n.with_locale(Owner.pick(:locale) || I18n.default_locale, &)
  end
end
