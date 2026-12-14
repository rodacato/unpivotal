require "io/console"

namespace :owner do
  desc "Create the only owner, or change the password, which ends every session and lets no GitHub account in"
  task password: :environment do
    abort "Aquí se entra con GitHub, así que la contraseña no abriría nada. Para cambiar de cuenta: bin/rails owner:github ID=1234567" if Rails.configuration.x.git_hub_login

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

    (Owner.first || Owner.create_without_password!).let_in_from_git_hub(uid)
    puts "Listo: entra la cuenta #{uid} de GitHub, y ninguna otra."
  end

  desc "End every open session"
  task sign_out_everywhere: :environment do
    puts "Sesiones cerradas: #{Session.delete_all}"
  end
end
