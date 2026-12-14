require "io/console"

namespace :owner do
  desc "Create the only owner, or change the password, which ends every session and lets no GitHub account in"
  task password: :environment do
    password = IO.console.getpass("Contraseña nueva (12 caracteres o más): ")
    confirmation = IO.console.getpass("Otra vez: ")

    owner = Owner.first_or_initialize
    if owner.update(password:, password_confirmation: confirmation)
      owner.identities.delete_all
      owner.sessions.delete_all
      puts "Contraseña guardada. Ninguna cuenta de GitHub puede entrar."
    else
      abort "No se guardó: la contraseña debe tener 12 caracteres o más y coincidir."
    end
  end

  desc "Let one GitHub account in, named by its number, which ends every session"
  task github: :environment do
    uid = ENV["ID"].to_s
    abort "Falta el número de la cuenta. Ejemplo: bin/rails owner:github ID=1234567" unless uid.match?(/\A[1-9]\d*\z/)

    Owner.transaction do
      # Whoever only uses GitHub never needs to know a password.
      owner = Owner.first || Owner.create!(password: SecureRandom.base58(32))
      owner.identities.find_or_initialize_by(provider: Identity::GIT_HUB).update!(uid:)
      owner.sessions.delete_all
    end
    puts "Listo: entra la cuenta #{uid} de GitHub, y ninguna otra."
  end

  desc "End every open session"
  task sign_out_everywhere: :environment do
    puts "Sesiones cerradas: #{Session.delete_all}"
  end
end
