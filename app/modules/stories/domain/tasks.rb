module Stories
  module Domain
    # What can happen to the tasks of a story. Pasting a list makes one task per line (rule 33).
    module Tasks
      MOST_AT_ONCE = 50
      LONGEST = 250
      # What a form lets paste at once: every task whole, with room for its marks and its line break.
      PASTED = MOST_AT_ONCE * (LONGEST + 10)
      # "- ", "* ", "• ", "1. " or "1) " at the start of a line.
      MARKER = /\A(?:[-*•]|\d+[.)])(?:[[:space:]]+|\z)/
      # "[ ]" or "[x]" after the marker. An x says that the task is already done.
      CHECKLIST = /\A\[([ xX])\](?:[[:space:]]+|\z)/

      # A task as it should be.
      Item = Data.define(:body, :done)
      # A task as it should be now, and the kind of event that tells it, or nil when there is nothing to tell.
      Edit = Data.define(:item, :event)

      module_function

      # The tasks of a pasted text, in its order. A line with nothing but a marker is no task.
      def lines(text)
        items = Texts.plain(text).split("\n").filter_map { |line| item(line) }
        return Refusal.new(:task_missing) if items.empty?
        return Refusal.new(:too_many_tasks) if items.size > MOST_AT_ONCE
        return Refusal.new(:task_too_long) if items.any? { |item| item.body.length > LONGEST }

        items
      end

      def item(line)
        text = Texts.one_line(line).sub(MARKER, "")
        mark = text[CHECKLIST, 1]
        body = text.sub(CHECKLIST, "")
        Item.new(body:, done: %w[x X].include?(mark)) unless body.empty?
      end
      private_class_method :item

      def check(saved, done:)
        return Edit.new(item: saved, event: nil) if saved.done == done

        Edit.new(item: saved.with(done:), event: done ? "task_done" : "task_reopened")
      end

      # was is the text that the writer had in front when they began.
      def correct(saved, body:, was:)
        text = Texts.one_line(body)
        return Refusal.new(:task_missing) if text.empty?
        return Refusal.new(:task_too_long) if text.length > LONGEST
        return Edit.new(item: saved, event: nil) if text == saved.body
        return Refusal.new(:changed_elsewhere) if saved.body != Texts.one_line(was)

        Edit.new(item: saved.with(body: text), event: "task_corrected")
      end
    end
  end
end
