class CreateIdentities < ActiveRecord::Migration[8.1]
  def change
    create_table :identities do |t|
      t.references :owner, null: false, foreign_key: true, index: false
      t.string :provider, null: false
      # The number of the account. A name can change hands.
      t.string :uid, null: false
      t.timestamps
      t.index %i[provider uid], unique: true
      t.index %i[owner_id provider], unique: true
    end
  end
end
