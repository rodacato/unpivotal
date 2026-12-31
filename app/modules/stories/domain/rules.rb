module Stories
  module Domain
    # What can happen to a story. Each rule returns a Change or a Refusal, and changes nothing itself.
    module Rules
      # Where a story goes in each list when it is added there.
      ENTRANCES = { "icebox" => :top, "current" => :top, "backlog" => :end }.freeze

      UNDOABLE = %w[started finished delivered accepted rejected estimated type_changed moved changed_project epic_changed archived restored].freeze

      # The changes that take a story along its path. An open story offers to undo the last one.
      STEPS = %w[started finished delivered accepted rejected].freeze

      # What only the owner says, so only the owner takes it back. An agent says it for them when it brings their words.
      DECISIONS = %w[accepted rejected].freeze

      # Also checked by the database.
      LONGEST_LINK = 500

      # A story named in a blocker: project is nil for the project of the story that waits.
      Reference = Data.define(:project, :number)

      # The project of a story and the space of that project.
      Home = Data.define(:project_id, :space_id)

      module_function

      def create(title:, type:, panel:, points: nil, description: "")
        place = ENTRANCES[panel] or return Refusal.new(:unknown_list)
        return Refusal.new(:title_missing) if Texts.blank?(title)
        return Refusal.new(:title_too_long) if Texts.too_long?(Texts.one_line(title), "title")
        return Refusal.new(:description_too_long) if Texts.too_long?(Texts.plain(description), "description")
        return Refusal.new(:unknown_type) unless Facts::TYPES.include?(type)
        return Refusal.new(:unknown_estimate) unless points.nil? || Facts::ESTIMATES.include?(points)

        story = Facts.new(id: nil, type:, list: panel, estimate: (points if type == "feature"))
        return Refusal.new(:needs_estimate) if story.unestimated? && !story.icebox?

        Change.new(story:, event: "created", place:)
      end

      # What the interface offers next. Every one is checked again when it is asked for. An idea first enters the plan.
      def next_steps(story)
        return [] if story.archived || story.icebox? || (story.blocked && story.unstarted?)
        return %w[accept] if story.release? && story.unstarted?

        { "unstarted" => %w[start], "started" => %w[finish], "finished" => %w[deliver], "delivered" => %w[accept reject] }
          .fetch(story.state, [])
      end

      def start(story)
        return Refusal.new(:archived) if story.archived
        return Refusal.new(:wrong_state) unless story.unstarted? && !story.release?
        return Refusal.new(:blocked) if story.blocked
        return Refusal.new(:needs_estimate) if story.unestimated?

        Change.new(story: story.with(state: "started", list: "current"), event: "started", place: story.list == "current" ? :end : :top)
      end

      # Open tasks ask once (rule 8). Only the owner answers, so an agent is told why and finishes nothing.
      def finish(story, actor:, today:, open_tasks: 0, despite_open_tasks: false)
        return Refusal.new(:archived) if story.archived
        return Refusal.new(:wrong_state) unless story.state == "started"
        return Refusal.new(:tasks_open) if open_tasks.positive? && !(despite_open_tasks && actor.owner?)
        return finished_chore(story, actor:, today:) if story.chore?

        Change.new(story: story.with(state: "finished", rejection_reason: nil), event: "finished", place: :end)
      end

      def deliver(story)
        return Refusal.new(:archived) if story.archived
        return Refusal.new(:wrong_state) unless story.state == "finished"

        Change.new(story: story.with(state: "delivered"), event: "delivered", place: :end)
      end

      def accept(story, actor:, today:)
        return Refusal.new(:archived) if story.archived
        ready = story.release? ? story.unstarted? && !story.icebox? : story.state == "delivered"
        return Refusal.new(:wrong_state) unless ready
        return Refusal.new(:only_the_owner_accepts) unless actor.owner?

        accepted(story, today:)
      end

      def reject(story, reason:, actor:)
        return Refusal.new(:archived) if story.archived
        return Refusal.new(:wrong_state) unless story.state == "delivered"
        return Refusal.new(:only_the_owner_rejects) unless actor.decides?
        return Refusal.new(:reason_missing) if Texts.blank?(reason)

        Change.new(story: story.with(state: "started", rejection_reason: reason.strip), event: "rejected", place: :end)
      end

      # An agent gives the first points on its own. Changing them is a decision of the owner.
      def estimate(story, points:, actor:)
        return Refusal.new(:archived) if story.archived
        return Refusal.new(:accepted_is_frozen) if story.accepted?
        return Refusal.new(:only_features_have_points) unless story.feature?
        return Refusal.new(:unknown_estimate) unless Facts::ESTIMATES.include?(points)
        return Refusal.new(:already_so) if story.estimate == points
        return Refusal.new(:only_the_owner_changes_points) if story.estimate && !actor.decides?

        Change.new(story: story.with(estimate: points), event: "estimated")
      end

      # A bug or chore already in the plan needs its points to become a feature.
      def change_type(story, type:, points: nil)
        return Refusal.new(:archived) if story.archived
        return Refusal.new(:accepted_is_frozen) if story.accepted?
        return Refusal.new(:unknown_type) unless Facts::TYPES.include?(type)
        return Refusal.new(:unknown_estimate) unless points.nil? || Facts::ESTIMATES.include?(points)
        return Refusal.new(:too_late_for_that_type) if type == "chore" && !story.chore? && %w[finished delivered].include?(story.state)
        return Refusal.new(:too_late_for_that_type) if type == "release" && !story.unstarted?

        changed = story.with(type:, estimate: type == "feature" ? points || story.estimate : nil, release_on: (story.release_on if type == "release"))
        return Refusal.new(:already_so) if changed == story
        return Refusal.new(:needs_estimate) if changed.unestimated? && !changed.icebox?

        Change.new(story: changed, event: "type_changed")
      end

      # An idea can get its points in the same move that takes it to the plan. Work in progress lives in Current, so it
      # starts again if it leaves.
      def move(story, to:, place:, lists:, points: nil)
        return Refusal.new(:archived) if story.archived
        return Refusal.new(:accepted_stays) if story.accepted?
        return Refusal.new(:unknown_list) unless Facts::LISTS.include?(to)
        return Refusal.new(:only_features_have_points) unless points.nil? || story.feature?
        return Refusal.new(:unknown_estimate) unless points.nil? || Facts::ESTIMATES.include?(points)

        moved = story.with(list: to, estimate: points || story.estimate, state: to == "current" ? story.state : "unstarted")
        return Refusal.new(:needs_estimate) if moved.unestimated? && !moved.icebox?
        return Refusal.new(:place_is_gone) unless %i[top end].include?(place) || (lists.in(to) - [ story.id ]).include?(place)
        return Refusal.new(:already_there) if story.list == to && lists.put(moved, place) == lists

        Change.new(story: moved, event: "moved", place:)
      end

      # Another project of the same space takes it as an idea at the top of its Icebox, outside its order (rule 10).
      def change_project(story, from:, to:)
        return Refusal.new(:archived) if story.archived
        return Refusal.new(:accepted_stays) if story.accepted?
        return Refusal.new(:other_space) unless from.space_id == to.space_id
        return Refusal.new(:already_there) if from.project_id == to.project_id

        Change.new(story: story.with(list: "icebox", state: "unstarted", epic_id: nil), event: "changed_project", place: :top)
      end

      # An epic of its own project, or none. epics are the ids of that project's epics.
      # leaving is the epic that it is taken out of, when that was said. Only the last change can be undone, so an agent
      # alone would take from the owner the way back from an Accept or a Reject.
      def change_epic(story, epic_id:, epics:, actor:, leaving: nil)
        return Refusal.new(:archived) if story.archived
        return Refusal.new(:not_in_that_epic) if leaving && story.epic_id != leaving
        return Refusal.new(:only_the_owner_regroups) if (story.accepted? || story.rejection_reason) && !actor.decides?
        return Refusal.new(:epic_gone) unless epic_id.nil? || epics.include?(epic_id)
        return Refusal.new(:already_so) if story.epic_id == epic_id

        Change.new(story: story.with(epic_id:), event: "epic_changed")
      end

      # A release may have a date, which says when it is late (rule 17). on is nil to take it away.
      def date_release(story, on:)
        return Refusal.new(:archived) if story.archived
        return Refusal.new(:only_releases_have_a_date) unless story.release?
        return Refusal.new(:accepted_is_frozen) if story.accepted?
        return Refusal.new(:already_so) if story.release_on == on

        Change.new(story: story.with(release_on: on), event: "dated")
      end

      # One link per story, kept and shown, never followed by the app (N1). url is nil to take it away.
      def link_pull_request(story, url:)
        return Refusal.new(:archived) if story.archived
        return Refusal.new(:not_a_web_address) unless url.nil? || web_address?(url)
        return Refusal.new(:already_so) if story.pull_request == url

        Change.new(story: story.with(pull_request: url), event: "pull_request_linked")
      end

      def web_address?(text)
        text.length <= LONGEST_LINK && text.match?(%r{\Ahttps?://[^\s/?#]+\S*\z})
      end

      def archive(story)
        return Refusal.new(:wrong_state) if story.archived

        Change.new(story: story.with(archived: true), event: "archived")
      end

      def restore(story)
        return Refusal.new(:wrong_state) unless story.archived

        Change.new(story: story.with(archived: false), event: "restored", place: :end)
      end

      # A sentence that says why the story cannot move. Returns it on one line.
      def block(story, reason:)
        return Refusal.new(:archived) if story.archived
        return Refusal.new(:accepted_is_done) if story.accepted?
        return Refusal.new(:blocker_missing) if Texts.blank?(reason)

        Texts.one_line(reason)
      end

      # The whole text "#14" or "knotty #14" names a story, of this project or of another one by its name. Anything else
      # is a sentence, and gives nil.
      def reference(text)
        found = Texts.one_line(text).match(/\A(?:(.+) )?#(\d{1,9})\z/)
        Reference.new(project: found[1], number: found[2].to_i) if found
      end

      # A story that waits for another of its space. waits are the pairs [waiting, blocking] of every story blocker that has
      # not ended, also those paused by an accept, so that undoing one never brings back a cycle. Returns the blocking id.
      def block_by(story, blocking_id:, waits:)
        return Refusal.new(:archived) if story.archived
        return Refusal.new(:accepted_is_done) if story.accepted?
        return Refusal.new(:blocks_itself) if blocking_id == story.id
        return Refusal.new(:already_so) if waits.include?([ story.id, blocking_id ])
        return Refusal.new(:cycle) if waits_for?(blocking_id, story.id, waits)

        blocking_id
      end

      def waits_for?(waiting, blocking, waits)
        seen, ahead = Set.new, [ waiting ]
        until ahead.empty?
          id = ahead.shift
          return true if id == blocking
          next unless seen.add?(id)

          ahead.concat(waits.filter_map { |from, to| to if from == id })
        end
        false
      end

      # Undoes the last change of a story, and only the last. Texts and notes are corrected, not undone.
      # An agent has no way to change a type, so it does not undo the one that the owner chose.
      # from and to are the homes when it takes the story back to a project, which may have changed space since.
      def undo(story, event:, last:, lists:, actor:, today:, from: nil, to: nil)
        return Refusal.new(:nothing_to_undo) unless last && last.id == event.id && UNDOABLE.include?(event.kind)
        return Refusal.new(:only_the_owner_undoes) if DECISIONS.include?(event.kind) && !actor.decides?
        return Refusal.new(:only_the_owner_undoes_a_type) if event.kind == "type_changed" && !actor.owner?
        return Refusal.new(:iteration_closed) if event.kind == "accepted" && accept_closed?(story, today:)
        return Refusal.new(:other_space) unless from&.space_id == to&.space_id

        before = story.with(**facts_before(event))
        before = before.with(release_on: nil) unless before.release?
        # A change told before Current was ordered by state has no place, and the story still has to rejoin its group.
        regroup = (:end if before.list == "current" && before.state != story.state)
        Change.new(story: before, event: "undone", place: place_before(event, before, lists) || regroup)
      end

      # An Accept stays once its iteration ends, because its points already count in the velocity.
      def accept_closed?(story, today:)
        story.accepted? && Iteration.monday_of(story.accepted_on) != Iteration.monday_of(today)
      end

      def facts_before(event)
        event.data.fetch("before").transform_keys(&:to_sym).tap do |facts|
          facts[:accepted_on] &&= Date.iso8601(facts[:accepted_on])
          facts[:release_on] &&= Date.iso8601(facts[:release_on])
        end
      end

      def place_before(event, story, lists)
        return unless event.data["place"]

        (event.data.dig("place", "before") & (lists.in(story.list) - [ story.id ])).first || :top
      end

      # A chore has nothing to deploy, so its Finish ends it for the owner. From an agent it still waits for their Accept.
      def finished_chore(story, actor:, today:)
        return accepted(story, today:) if actor.owner?
        return Refusal.new(:only_the_owner_accepts) unless actor.agent?

        Change.new(story: story.with(state: "delivered", rejection_reason: nil), event: "delivered", place: :end)
      end

      def accepted(story, today:)
        Change.new(story: story.with(state: "accepted", accepted_on: today, rejection_reason: nil, list: "current"),
                   event: "accepted", place: story.list == "current" ? :end : :top)
      end
      private_class_method :finished_chore, :accepted, :facts_before, :place_before, :waits_for?
    end
  end
end
