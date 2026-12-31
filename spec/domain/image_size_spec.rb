require_relative "../domain_helper"

RSpec.describe ImageSize do
  def webp(kind, rest) = "RIFF\0\0\0\0WEBP#{kind}\0\0\0\0".b + rest.b

  it "reads the width and the height of a PNG" do
    expect(described_class.of("\x89PNG\r\n\x1A\n\0\0\0\rIHDR".b + [ 640, 480 ].pack("NN"))).to eq([ 640, 480 ])
  end

  it "reads the three kinds of WebP" do
    expect(described_class.of(webp("VP8 ", "\0\0\0\x9D\x01\x2A".b + [ 640, 480 ].pack("vv")))).to eq([ 640, 480 ])
    expect(described_class.of(webp("VP8L", "\x2F".b + [ 639 | (479 << 14) ].pack("V")))).to eq([ 640, 480 ])
    expect(described_class.of(webp("VP8X", "\0\0\0\0".b + [ 639 ].pack("V")[0, 3] + [ 479 ].pack("V")[0, 3]))).to eq([ 640, 480 ])
  end

  it "says nothing of an image that is cut, or of another kind" do
    expect(described_class.of("\x89PNG\r\n\x1A\n\0\0\0\rIHDR\0\0".b)).to be_nil
    expect(described_class.of("GIF89a".b)).to be_nil
  end
end
