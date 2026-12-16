module Stories
  module Domain
    # How a label is written (rule 26). The screen and the agents write it the same way, so one label is never two.
    module Labels
      LONGEST = 40
      # A comma would read as two labels, and a colon or quotes would break etiqueta:"…" in a search.
      UNWRITABLE = /[,:"]/

      module_function

      # The label as it is kept: one line, in small letters, accents as written. Or the Refusal that says why not.
      def name(text)
        name = Texts.one_line(Texts.plain(text)).downcase
        return Refusal.new(:label_missing) if name.empty?
        return Refusal.new(:label_too_long) if name.length > LONGEST
        return Refusal.new(:label_unwritable) if name.match?(UNWRITABLE)

        name
      end
    end
  end
end
