# Invented data for development. Production starts empty: its owner is created with bin/rails owner:password.
if Rails.env.development?
  Owner.first || Owner.create!(password: "solo-para-desarrollo")
end
