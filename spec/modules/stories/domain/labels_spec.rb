require "domain_helper"

RSpec.describe Stories::Domain::Labels do
  def refused(reason) = eq(Stories::Domain::Refusal.new(reason))

  it "keeps a label on one line, in small letters, with its accents and spaces" do
    expect(described_class.name("  Necesita   DISEÑO\n")).to eq("necesita diseño")
  end

  it "refuses an empty label" do
    expect(described_class.name(" \n ")).to refused(:label_missing)
  end

  it "takes up to 40 characters" do
    expect(described_class.name("a" * 40)).to eq("a" * 40)
    expect(described_class.name("a" * 41)).to refused(:label_too_long)
  end

  it "refuses what would read as two labels or break a search" do
    [ "pagos, cobros", "etiqueta:pagos", "\"pagos\"" ].each do |text|
      expect(described_class.name(text)).to refused(:label_unwritable)
    end
  end
end
