# Everything that belongs to some spaces, each row whole, nested the way it belongs, and the weeks off, which shape every
# plan. It leaves out the owner's password and sessions, and the agents with their tokens. What an agent did is in the history.
class Export
  # Goes up when a file of before could no longer be read the same way.
  FORMAT = 2

  def initialize(spaces, now:)
    @spaces = spaces
    @now = now
  end

  def as_json(*)
    { format: FORMAT, exported_at: @now, spaces: @spaces.map { |space| space_row(space) }, weeks_off: WeekOff.order(:id).map(&:attributes) }.as_json
  end

  # Locks the images and the logos of these spaces until the transaction ends, before any of them is listed.
  def hold_images
    Image.where(story: Story.where(project: Project.where(space_id: @spaces.map(&:id)))).lock("FOR SHARE").ids
    ProjectLogo.where(project: Project.where(space_id: @spaces.map(&:id))).lock("FOR SHARE").ids
  end

  # The ids of the images that the file names, whose bytes go beside it.
  def image_ids
    tables.fetch(:images).values.flatten.map(&:id)
  end

  def logo_ids
    tables.fetch(:logos).values.flatten.map(&:id)
  end

  private

  def space_row(space)
    space.attributes.merge(projects: rows(:projects, space.id) { |project| project_row(project) })
  end

  def project_row(project)
    project.attributes.merge(pauses: rows(:pauses, project.id), repositories: rows(:repositories, project.id), labels: rows(:labels, project.id), epics: rows(:epics, project.id),
                             logos: rows(:logos, project.id) { |logo| logo.attributes.merge("file" => logo.path) },
                             stories: rows(:stories, project.id) { |story| story_row(story) })
  end

  def story_row(story)
    story.attributes.merge(%i[tasks notes blockers events replaced_texts story_labels story_aliases].index_with { |name| rows(name, story.id) },
                           images: rows(:images, story.id) { |image| image.attributes.merge("file" => image.path) })
  end

  def rows(name, owner_id, &row)
    tables.fetch(name).fetch(owner_id, []).map(&(row || :attributes))
  end

  # Each table is read once and grouped by what its rows belong to.
  def tables
    @tables ||= begin
      projects = Project.where(space_id: @spaces.map(&:id))
      stories = Story.where(project: projects)
      {
        projects: projects.order(:id).group_by(&:space_id),
        pauses: ProjectPause.where(project: projects).order(:id).group_by(&:project_id),
        repositories: ProjectRepository.where(project: projects).order(:id).group_by(&:project_id),
        logos: ProjectLogo.without_data.where(project: projects).order(:id).group_by(&:project_id),
        stories: stories.order(:id).group_by(&:project_id),
        labels: Label.where(project: projects).order(:id).group_by(&:project_id),
        epics: Epic.where(project: projects).order(:id).group_by(&:project_id),
        story_labels: StoryLabel.where(story: stories).order(:id).group_by(&:story_id),
        story_aliases: StoryAlias.where(story: stories).order(:id).group_by(&:story_id),
        tasks: Task.where(story: stories).order(:id).group_by(&:story_id),
        images: Image.without_data.where(story: stories).order(:id).group_by(&:story_id),
        notes: Note.where(story: stories).order(:id).group_by(&:story_id),
        blockers: Blocker.where(story: stories).order(:id).group_by(&:story_id),
        events: Event.where(story: stories).order(:id).group_by(&:story_id),
        replaced_texts: ReplacedText.where(story: stories).order(:id).group_by(&:story_id)
      }
    end
  end
end
