# Builds invented projects through the same use cases that the app runs.
module BoardHelper
  THURSDAY = Time.zone.local(2026, 12, 10, 10)

  def create_project(name: "Cafetería Nube", space: "Freelance", repositories: [], **attributes)
    space = Space.find_or_create_by!(name: space)
    space.projects.create!(name:, began_on: Date.new(2026, 12, 7), **attributes) do |project|
      repositories.each { |address| project.repositories.build(address:) }
    end
  end

  def add_story(project, title = "Pagar con tarjeta guardada", panel: "backlog", points: 3, **options)
    Story.find(run(:Create, project.id, title:, panel:, points:, **options).value!.story_id)
  end

  # Runs a use case of Stories with the database and a fixed time.
  def run(use_case, id, now: THURSDAY, actor: Actor::OWNER, **inputs)
    Stories::UseCases.const_get(use_case).new(clock: FixedClock.new(now: now.in_time_zone)).call(id, actor:, **inputs)
  end

  def refused(reason)
    eq(Dry::Monads::Failure(Stories::Domain::Refusal.new(reason)))
  end

  def take(story, *steps, now: THURSDAY)
    steps.each do |step|
      run(step.capitalize.to_sym, story.id, now:, **(step == "reject" ? { reason: "Falta el caso vacío." } : {})).value!
    end
    story.reload
  end

  def titles(project, list)
    project.stories.kept.where(list:).in_order.pluck(:title)
  end
end
