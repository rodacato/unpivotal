require "rails_helper"

RSpec.describe Owner do
  it "is only one, and the database refuses a second" do
    Owner.create!(password: "una-clave-inventada")

    expect { Owner.create!(password: "otra-clave-inventada") }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "needs a password of at least 12 characters" do
    expect(Owner.new(password: "corta")).not_to be_valid
  end
end
