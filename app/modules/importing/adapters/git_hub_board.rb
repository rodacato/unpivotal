module Importing
  module Adapters
    # Reads a GitHub board, as `gh project item-list --format json` writes it, and says it in our words.
    class GitHubBoard
      include Ports::Source
      include Dry::Monads[:result]

      STAGES = {
        "done" => %w[done closed accepted], "delivered" => %w[delivered], "finished" => [ "finished", "in review" ],
        "started" => [ "in progress", "started" ], "ready" => %w[ready todo blocked],
        "idea" => [ "", "draft", "backlog", "icebox", "researching" ]
      }.flat_map { |stage, names| names.map { |name| [ name, stage ] } }.to_h.freeze
      TYPES = { "bug" => "bug", "debt" => "chore", "ops" => "chore", "chore" => "chore", "refactor" => "chore",
                "decision" => "chore", "research" => "chore" }.freeze
      # What is already somewhere else in the story, or says nothing about it.
      NOT_FACTS = %w[id title status kind type content repository assignees reviewers].freeze
      LAST = Float::INFINITY

      def read(text)
        text = text.dup.force_encoding(Encoding::UTF_8)
        return refused(:not_json) unless text.valid_encoding?

        export = JSON.parse(text.delete_prefix("\uFEFF"))
        return refused(:not_a_board) unless export.is_a?(Hash)

        checked = GitHubBoardContract.new.call(export)
        return refused_by(checked, export) if checked.failure?

        pull_requests, items = export["items"].partition { |item| item["content"]["type"] == "PullRequest" }
        Success(Domain::Board.new(items: items.map { |item| item_from(item) }, pull_requests: pull_requests.size, unknown: unknown_in(items)))
      rescue JSON::ParserError
        refused(:not_json)
      end

      private

      def refused(reason, **details)
        Failure(Domain::Refusal.new(reason:, details:))
      end

      # One problem at a time, the one that explains the others first.
      def refused_by(checked, export)
        path, reason = checked.errors.map { |error| [ error.path, error.text ] }.first
        return refused(:cut_short, count: export["items"].size, total: export["totalCount"]) if reason == "cut_short"
        return refused(:item_is_wrong, number: path[1] + 1) if path.size > 1

        refused(path == [ :items ] && export["items"] == [] ? :empty_board : :not_a_board)
      end

      def item_from(item)
        Domain::Item.new(
          title: storable(item["title"]), description: storable(description_of(item)), type: TYPES.fetch((item["kind"] || item["type"]).to_s.downcase, "feature"),
          stage: STAGES.fetch(item["status"].to_s.downcase, "idea"), rank: rank_of(item["priority"])
        )
      end

      # P1 goes before P2, and what has no priority after all the others.
      def rank_of(priority)
        priority.is_a?(Numeric) ? priority : priority.to_s[/\d+/]&.to_i || LAST
      end

      # PostgreSQL keeps no null characters.
      def storable(text)
        text.delete("\u0000")
      end

      # The body, and under it what the board knew and unpivotal has no place for.
      def description_of(item)
        facts = item.except(*NOT_FACTS).filter_map do |name, value|
          said = [ value ].flatten.filter_map { |one| words_of(one) }.join(", ")
          "#{name.capitalize}: #{said}" unless said.empty?
        end
        origin = [ "De GitHub", item.dig("content", "url"), item["status"], *facts ].compact_blank.join(" · ")
        [ item.dig("content", "body"), origin ].compact_blank.join("\n\n")
      end

      # A milestone and an iteration come with their dates, and are known by their title.
      def words_of(value)
        case value
        when String, Numeric then value.to_s
        when Hash then value["title"].presence
        end
      end

      def unknown_in(items)
        items.map { |item| item["status"].to_s }.uniq.reject { |status| STAGES.key?(status.downcase) }
      end
    end
  end
end
