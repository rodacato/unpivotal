module Importing
  module Adapters
    # Keeps the files in a folder that only the app reads. They hold private text, so an old one is as good as gone, and it
    # is deleted when somebody asks for it or a new one arrives.
    class TemporaryFiles
      include Ports::Files

      KEPT_FOR = 1.hour
      ID = /\A\h{32}\z/

      def initialize(folder: Rails.root.join("tmp/imports"))
        @folder = folder
      end

      def keep(text)
        FileUtils.mkdir_p(@folder, mode: 0o700)
        forget_old_ones
        SecureRandom.hex(16).tap { |id| File.binwrite(path(id), text, perm: 0o600) }
      end

      def find(id)
        forget_old_ones
        File.binread(path(id)) if id.to_s.match?(ID) && File.exist?(path(id))
      end

      def delete(id)
        FileUtils.rm_f(path(id)) if id.to_s.match?(ID)
      end

      def delete_all
        FileUtils.rm_f(Dir.glob(path("*")))
      end

      private

      def path(id)
        File.join(@folder, "#{id}.json")
      end

      def forget_old_ones
        Dir.glob(path("*")).each { |file| FileUtils.rm_f(file) if File.mtime(file) < KEPT_FOR.ago }
      end
    end
  end
end
