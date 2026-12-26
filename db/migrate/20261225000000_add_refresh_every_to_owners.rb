# The seconds between two refreshes of a board, which the owner picks in the settings of the account. Zero is off.
class AddRefreshEveryToOwners < ActiveRecord::Migration[8.1]
  def change
    add_column :owners, :refresh_every, :integer, null: false, default: 30
    add_check_constraint :owners, "refresh_every IN (0, 15, 30, 60)", name: "owners_refresh_every_is_known"
  end
end
