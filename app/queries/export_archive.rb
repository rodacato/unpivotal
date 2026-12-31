require "rubygems/package"

# The export as one .tar: export.json, and each image and logo under the name that the JSON gives it. It is written to a file that
# nobody else can open, one image in memory at a time, and read back in parts.
class ExportArchive
  CHUNK = 64 * 1024

  def initialize(export)
    @export = export
  end

  # An open file already unlinked: its disk space is freed when it is closed, also if the download is cut.
  def file
    file = Tempfile.create("export", binmode: true)
    File.unlink(file.path)
    write(file)
    file.tap(&:rewind)
  rescue StandardError
    file&.close
    raise
  end

  def self.chunks(file)
    Enumerator.new do |out|
      while (part = file.read(CHUNK))
        out << part
      end
    ensure
      file.close
    end
  end

  private

  # The images are held before the JSON names them, so removing one waits until the file is whole.
  def write(file)
    Image.transaction do
      @export.hold_images
      Gem::Package::TarWriter.new(file) do |tar|
        add(tar, "export.json", JSON.pretty_generate(@export.as_json))
        @export.image_ids.each { |id| Image.find(id).then { |image| add(tar, image.path, image.data) } }
        @export.logo_ids.each { |id| ProjectLogo.find(id).then { |logo| add(tar, logo.path, logo.data) } }
      end
    end
  end

  def add(tar, name, bytes)
    tar.add_file_simple(name, 0o600, bytes.bytesize) { |entry| entry.write(bytes) }
  end
end
