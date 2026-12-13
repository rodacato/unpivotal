# Builds invented projects through the same commands that the app uses.
module BoardHelper
  THURSDAY = Time.zone.local(2026, 12, 10, 10)

  def create_project(name: "Cafetería Nube", space: "Freelance", **attributes)
    space = Space.find_or_create_by!(name: space)
    space.projects.create!(name:, began_on: Date.new(2026, 12, 7), **attributes)
  end

  def add_story(project, title = "Pagar con tarjeta guardada", panel: "backlog", points: 3, **options)
    CreateStory.call(project, title:, panel:, points:, actor: "owner", now: THURSDAY, **options).story
  end

  def accept_story(story, actor: "owner", now: THURSDAY)
    Stories::UseCases::Accept.new(clock: FixedClock.new(now: now.in_time_zone)).call(story.id, actor:)
  end

  def take(story, *steps, now: THURSDAY)
    steps.each do |step|
      next accept_story(story, now:).value! if step == "accept"

      result = ChangeState.call(story, step:, actor: "owner", reason: "Falta el caso vacío.", now:)
      raise "#{step}: #{result.reason}" if result.is_a?(Stories::Domain::Refusal)
    end
    story.reload
  end

  def titles(project, list)
    project.stories.kept.where(list:).in_order.pluck(:title)
  end
end
