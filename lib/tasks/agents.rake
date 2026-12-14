namespace :agents do
  desc "Revoke every token, so no agent can enter until the owner creates new ones"
  task revoke_tokens: :environment do
    puts "Tokens revocados: #{AgentToken.revoke_all}"
  end
end
