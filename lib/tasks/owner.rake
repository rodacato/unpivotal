require "io/console"

namespace :owner do
  # Ending the sessions does not close the app to the agents, and whoever does it in a hurry has to know.
  def say_if_agents_can_enter
    live = AgentToken.live.count
    puts "Siguen abiertos #{live} tokens de agentes. Para cerrarlos: bin/rails agents:revoke_tokens" if live.positive?
  end

  desc "Create the only owner, or change the password, which ends every session and lets no GitHub account in"
  task password: :environment do
    abort "Aquí se entra con GitHub, así que la contraseña no abriría nada. Para cambiar de cuenta: bin/rails owner:github ID=1234567" if Rails.configuration.x.git_hub_login

    password = IO.console.getpass("Contraseña nueva (12 caracteres o más): ")
    confirmation = IO.console.getpass("Otra vez: ")

    owner = Owner.first_or_initialize
    # Rails takes an empty password as one that does not change.
    if password.present? && owner.update(password:, password_confirmation: confirmation)
      owner.identities.delete_all
      owner.sessions.delete_all
      puts "Contraseña guardada. Ninguna cuenta de GitHub puede entrar."
      say_if_agents_can_enter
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
    say_if_agents_can_enter
  end

  desc "End every open session"
  task sign_out_everywhere: :environment do
    puts "Sesiones cerradas: #{Session.delete_all}"
    say_if_agents_can_enter
  end
end
