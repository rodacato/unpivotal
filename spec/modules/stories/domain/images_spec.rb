require "domain_helper"

RSpec.describe Stories::Domain::Images do
  def refused(reason) = eq(Stories::Domain::Refusal.new(reason))

  describe ".image" do
    it "knows a PNG, a JPEG, a WebP and a GIF by their first bytes, whatever they are called" do
      kinds = [ TestImages::PNG, TestImages::JPEG, TestImages::WEBP, TestImages::GIF ].map { |data| described_class.image(filename: "foto.txt", data:).content_type }

      expect(kinds).to eq(%w[image/png image/jpeg image/webp image/gif])
    end

    it "refuses an SVG or a page, even when its name ends in .png" do
      expect(described_class.image(filename: "boceto.png", data: TestImages::SVG)).to refused(:image_kind)
      expect(described_class.image(filename: "boceto.png", data: TestImages::PAGE)).to refused(:image_kind)
    end

    it "refuses an image over 10 MB, and takes one of exactly 10 MB" do
      at_most = TestImages::PNG + ("\0" * (described_class::LARGEST - TestImages::PNG.bytesize))

      expect(described_class.image(filename: "grande.png", data: at_most + "\0")).to refused(:image_too_big)
      expect(described_class.image(filename: "justa.png", data: at_most)).to be_a(described_class::Item)
    end

    it "refuses nothing at all" do
      expect(described_class.image(filename: "vacía.png", data: "".b)).to refused(:image_missing)
    end
  end

  describe ".name" do
    it "keeps only the file's own name, without folders or control characters" do
      expect(described_class.name("C:\\capturas\\pantalla\u0007 1.png", "image/png")).to eq("pantalla 1.png")
    end

    it "names a pasted image by its kind" do
      expect(described_class.name("", "image/webp")).to eq("imagen.webp")
    end

    it "shortens a long name and keeps its end" do
      name = described_class.name("#{"a" * 200}-final.png", "image/png")

      expect(name.length).to eq(described_class::LONGEST_NAME)
      expect(name).to end_with("a-final.png")
    end
  end
end
