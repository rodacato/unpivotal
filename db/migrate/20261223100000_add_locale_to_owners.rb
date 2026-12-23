# The language of the interface, which the owner picks in the settings of the account.
class AddLocaleToOwners < ActiveRecord::Migration[8.1]
  def change
    add_column :owners, :locale, :string, null: false, default: "es"
    add_check_constraint :owners, "locale IN ('es', 'en')", name: "owners_locale_is_known"
  end
end
