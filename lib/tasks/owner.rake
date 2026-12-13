require "io/console"

namespace :owner do
  desc "Create the only owner, or change the password, which ends every session"
  task password: :environment do
    password = IO.console.getpass("Contraseña nueva (12 caracteres o más): ")
    confirmation = IO.console.getpass("Otra vez: ")

    owner = Owner.first_or_initialize
    if owner.update(password:, password_confirmation: confirmation)
      owner.sessions.delete_all
      puts "Contraseña guardada."
    else
      abort "No se guardó: la contraseña debe tener 12 caracteres o más y coincidir."
    end
  end

  desc "End every open session"
  task sign_out_everywhere: :environment do
    puts "Sesiones cerradas: #{Session.delete_all}"
  end
end
