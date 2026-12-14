require "io/console"

namespace :purge do
  desc "Delete a story for good, with its history: bin/rails purge:story STORY=142"
  task story: :environment do
    story = Story.find_by(id: ENV["STORY"]) or abort "No hay una historia con ese número. Ejemplo: bin/rails purge:story STORY=142"

    purge_after_asking(story, name: story.title, label: "Historia ##{story.id} de #{story.project.name}")
  end

  desc "Delete a space for good, with its projects and their history: bin/rails purge:space SPACE=Personal"
  task space: :environment do
    space = Space.find_by("lower(name) = lower(?)", ENV["SPACE"].to_s.squish) or abort "No hay un espacio con ese nombre. Ejemplo: bin/rails purge:space SPACE=Personal"

    purge_after_asking(space, name: space.name, label: "Espacio completo")
  end

  def purge_after_asking(story_or_space, name:, label:)
    console = IO.console or abort "Este comando necesita una terminal, para que escribas el nombre."
    purge = Stories::Adapters::Purge.new(story_or_space)

    puts "#{label}: #{name}", "", "Se borraría para siempre:"
    purge.counts.each { |table, count| puts "  #{I18n.t("purge.#{table}", count:)}" if count.positive? }
    puts "", "No se puede deshacer. Los respaldos anteriores lo conservan hasta que caducan.", ""
    console.print "Escribe su nombre completo para borrarlo: "
    abort "El nombre no coincide. No se borró nada." unless console.gets.to_s.squish == name.squish

    purge.call
    # A board that was uploaded and left halfway may hold the same text.
    Importing::Adapters::TemporaryFiles.new.delete_all
    puts "Listo, se borró."
  end
end
