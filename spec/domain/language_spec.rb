require "domain_helper"

RSpec.describe Language do
  it "is the language that most texts lean to" do
    texts = [ "Pagar el pedido con la tarjeta", "Fix the login for the API", "Ver los pedidos de la semana" ]
    expect(described_class.most_used(texts)).to eq("es")
  end

  it "is English when most texts are written in English" do
    texts = [ "Show the orders of this week", "Pay with a card in the store", "Ver los pedidos" ]
    expect(described_class.most_used(texts)).to eq("en")
  end

  it "is Spanish when the texts are tied" do
    expect(described_class.most_used([ "Fix the login for the API", "Ver los pedidos de la semana" ])).to eq("es")
  end

  it "is Spanish when no text leans either way" do
    expect(described_class.most_used([ "CI/CD", "OAuth 2.0", "" ])).to eq("es")
  end

  it "is Spanish when there are no texts" do
    expect(described_class.most_used([])).to eq("es")
  end
end
