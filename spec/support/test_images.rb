# The smallest files of each kind, made by hand: a 1×1 pixel each, and pages that pretend to be images.
module TestImages
  PNG = [ "89504e470d0a1a0a0000000d4948445200000001000000010806000000" \
          "1f15c4890000000d4944415478da63f8cfc0f01f0005000201a3e3c2bd0000000049454e44ae426082" ].pack("H*").freeze
  GIF = "GIF89a\x01\x00\x01\x00\x80\x00\x00\x00\x00\x00\xFF\xFF\xFF!\xF9\x04\x01\x00\x00\x00\x00,\x00\x00\x00\x00\x01\x00\x01\x00\x00\x02\x02D\x01\x00;".b.freeze
  JPEG = "\xFF\xD8\xFF\xE0\x00\x10JFIF\x00\x01\x01\x00\x00\x01\x00\x01\x00\x00\xFF\xD9".b.freeze
  WEBP = "RIFF\x1A\x00\x00\x00WEBPVP8L\x0D\x00\x00\x00\x2F\x00\x00\x00\x10\x07\x10\x11\x11\x88\x88\xFE\x07\x00".b.freeze
  SVG = %(<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>).b.freeze
  # A gray PNG of the size that is asked, for what depends on its measures.
  def self.png(width, height = width)
    chunk = ->(kind, data) { [ data.bytesize ].pack("N") + kind + data + [ Zlib.crc32(kind + data) ].pack("N") }
    "\x89PNG\r\n\x1A\n".b + chunk.("IHDR", [ width, height, 8, 0, 0, 0, 0 ].pack("NNCCCCC")) +
      chunk.("IDAT", Zlib::Deflate.deflate(("\0" + "\x80".b * width) * height)) + chunk.("IEND", "")
  end

  PAGE = "<!DOCTYPE html><title>No soy una imagen</title>".b.freeze
end
