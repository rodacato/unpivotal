# How many pixels an image measures, read from its first bytes, so nothing has to open it.
module ImageSize
  # What is enough to find it in every kind below.
  HEAD = 30

  module_function

  # [width, height] of a PNG or a WebP, or nil when the bytes do not say it.
  def of(head)
    return png(head) if head.byteslice(12, 4) == "IHDR"

    case head.byteslice(12, 4)
    when "VP8X" then webp_extended(head)
    when "VP8L" then webp_lossless(head)
    when "VP8 " then webp_lossy(head)
    end
  end

  def png(head) = whole(head.byteslice(16, 8), 8)&.unpack("NN")

  # Each side is written less one, in three bytes.
  def webp_extended(head)
    bytes = whole(head.byteslice(24, 6), 6)&.bytes or return
    bytes.each_slice(3).map { |low, middle, high| low + (middle << 8) + (high << 16) + 1 }
  end

  # Each side is written less one, in 14 bits.
  def webp_lossless(head)
    bits = whole(head.byteslice(21, 4), 4)&.unpack1("V") or return
    [ (bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1 ]
  end

  # The two bits over each side say how to stretch it, and no browser does.
  def webp_lossy(head)
    whole(head.byteslice(26, 4), 4)&.unpack("vv")&.map { |side| side & 0x3FFF }
  end

  def whole(bytes, length) = (bytes if bytes&.bytesize == length)
end
