require_relative "../domain_helper"

RSpec.describe ProjectMark do
  it "takes the initials of a name with several words, up to four" do
    expect(described_class.letters_from("Cafetería Nube")).to eq("CN")
    expect(described_class.letters_from("mi-feria de los libros usados")).to eq("MFDL")
  end

  it "takes the start of a single long word, and the whole of a short one" do
    expect(described_class.letters_from("Recetario")).to eq("REC")
    expect(described_class.letters_from("Ocio")).to eq("OCIO")
  end

  it "keeps accents and numbers, and leaves out signs" do
    expect(described_class.letters_from("Ánimo 2026")).to eq("Á2")
    expect(described_class.clean(" c. n! ")).to eq("CN")
    expect(described_class.letters_from("—")).to eq("")
  end

  it "gives projects created one after the other different colors, always the same to each" do
    colors = (1..8).map { |id| described_class.color_for(id) }

    expect(colors.uniq.size).to eq(8)
    expect(described_class.color_for(9)).to eq(described_class.color_for(1))
  end
end
