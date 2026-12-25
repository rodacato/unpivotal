class AddConfidentialToProjects < ActiveRecord::Migration[8.1]
  def change
    add_column :projects, :confidential, :boolean, default: false, null: false
  end
end
