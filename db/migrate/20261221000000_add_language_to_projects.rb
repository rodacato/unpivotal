# The language in which agents write a project's texts. A project that exists keeps the one that its stories already use.
class AddLanguageToProjects < ActiveRecord::Migration[8.1]
  def up
    add_column :projects, :language, :string, default: "es", null: false
    add_check_constraint :projects, "language IN ('es', 'en')", name: "projects_language"

    select_values("SELECT id FROM projects").each do |id|
      texts = select_rows("SELECT title, description FROM stories WHERE project_id = #{Integer(id)}").flatten
      execute "UPDATE projects SET language = #{quote(Language.most_used(texts))} WHERE id = #{Integer(id)}"
    end
  end

  def down
    remove_column :projects, :language
  end
end
