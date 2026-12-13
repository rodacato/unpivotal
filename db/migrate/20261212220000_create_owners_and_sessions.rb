class CreateOwnersAndSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :owners do |t|
      t.string :password_digest, null: false
      # Always true and unique, so the database refuses a second owner.
      t.boolean :only_one, null: false, default: true, index: { unique: true }
      t.timestamps
      t.check_constraint "only_one", name: "owners_only_one"
    end

    create_table :sessions do |t|
      t.references :owner, null: false, foreign_key: true
      t.timestamps
    end
  end
end
