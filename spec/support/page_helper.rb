# Reads the page the way a person does: by panel, by row and by button.
module PageHelper
  # The letters of a project's mark are left out, as a screen reader does: its name is always beside them.
  def page
    page_with_marks.tap { |html| html.css(".project-mark text").each(&:remove) }
  end

  def page_with_marks
    Nokogiri::HTML5(response.body)
  end

  def panel(name)
    page.at_css("section[aria-label='#{name}']")
  end

  # The address of a story's page, by its project and its number. Its changes still go to story_path, by id.
  def page_of(story, **options)
    project_story_page_path(story.project_id, story.number, **options)
  end

  # As a wide window shows it: the title that opens the list of panels is there only in a narrow one.
  def panel_text(name)
    shown = panel(name)&.dup
    shown&.css(".panel-switch")&.each(&:remove)
    shown&.text.to_s.squish
  end

  def row(story)
    page.at_css("#story-#{story.id}")
  end

  # Sends the form of a button as the browser would, from the page that is open. A disabled button cannot be pressed.
  def press(label, inside: page, with: {})
    button = inside.css("button:not([disabled]), input[type=submit]:not([disabled])").find { |candidate| [ candidate["aria-label"], candidate.text.squish, candidate["value"] ].include?(label) }
    raise "There is no button #{label}" unless button

    form = button.ancestors("form").first
    fields = form.css("input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }
    fields[button["name"]] = button["value"] if button["name"]
    submit(form, fields.merge(with.stringify_keys))
  end

  def submit(form, fields)
    from = request.fullpath
    post form["action"], params: fields, headers: { "Referer" => "http://www.example.com#{from}" }
    follow_redirect! while response.redirect?
  end

  def notice
    page.at_css("#notice").text.squish
  end
end
