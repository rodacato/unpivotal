# Where the project menu can lead besides a project (rule 39). Each place is a link: nothing here changes a story, because
# Enter opens the first match. A new place is one more line.
module FinderHelper
  Place = Data.define(:name, :path, :words, :fact, :turbo_action)

  def finder_pages
    pages = [
      place("home.sidebar.my_work", root_path), place("home.sidebar.side_by_side", side_by_side_path), place("home.sidebar.summary", summary_path),
      place("home.sidebar.cycle", cycle_path), place("layouts.account.settings", settings_path)
    ]
    return pages unless @project&.persisted?

    [ place("layouts.sidebar.project_settings", edit_project_path(@project), fact: @project.name_was), *pages ]
  end

  def finder_actions
    actions = [ place("layouts.switcher.new_project", new_project_path(space_id: @project&.space_id || @space&.id)), place("layouts.switcher.import_board", new_import_path) ]
    return actions unless @project&.persisted?

    [ place("layouts.top_bar.new_story", new_story_path_here, fact: @project.name_was, turbo_action: ("replace" if on_board?)), *actions ]
  end

  def new_story_path_here
    on_board? ? board_path(@state, adding: "icebox", focus: nil) : project_path(@project, adding: "icebox")
  end

  private

  # Found by its name in either language, whichever the interface is in.
  def place(key, path, fact: nil, turbo_action: nil)
    Place.new(name: t(key), path:, fact:, turbo_action:, words: I18n.available_locales.map { |locale| I18n.t(key, locale:) }.push(fact).compact.uniq.join(" "))
  end
end
