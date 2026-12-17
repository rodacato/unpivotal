module Stories
  module Domain
    # What an image of a story may be. Its kind comes from its first bytes, never from what the browser says it is, so an
    # SVG or a page named .png is refused.
    module Images
      LARGEST = 10 * 1024 * 1024
      LONGEST_NAME = 120
      KINDS = {
        "image/png" => "\x89PNG\r\n\x1A\n".b,
        "image/jpeg" => "\xFF\xD8\xFF".b,
        "image/gif" => [ "GIF87a".b, "GIF89a".b ]
      }.freeze

      Item = Data.define(:filename, :content_type, :data)

      module_function

      def image(filename:, data:)
        return Refusal.new(:image_missing) if data.nil? || data.empty?
        return Refusal.new(:image_too_big) if data.bytesize > LARGEST

        content_type = kind(data.byteslice(0, 12).b)
        return Refusal.new(:image_kind) unless content_type

        Item.new(filename: name(filename, content_type), content_type:, data:)
      end

      def kind(head)
        return "image/webp" if head.start_with?("RIFF".b) && head.byteslice(8, 4) == "WEBP".b

        KINDS.find { |_, marks| Array(marks).any? { |mark| head.start_with?(mark) } }&.first
      end

      # What the owner sees under it. A pasted image has no name, so it takes one from its kind.
      def name(filename, content_type)
        plain = File.basename(filename.to_s.tr("\\", "/")).gsub(/[[:cntrl:]]/, "").squeeze(" ").strip
        plain = "imagen.#{content_type.delete_prefix("image/")}" if plain.empty? || plain.start_with?(".")
        plain.length > LONGEST_NAME ? "#{plain[0, LONGEST_NAME - 12]}…#{plain[-11..]}" : plain
      end
    end
  end
end
