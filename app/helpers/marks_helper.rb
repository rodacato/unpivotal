module MarksHelper
  # In pixels. It is drawn at no other size: small in a line of text, large in the settings.
  MARK_SIZES = { small: 16, normal: 24, large: 64 }.freeze
  # By how many letters there are, in a square of 32.
  LETTER_SIZES = { 1 => 18, 2 => 16, 3 => 11.5, 4 => 8.5 }.freeze
  # A tab of the browser draws it so small that only these are read.
  LETTERS_ALONE = 2

  # It always goes beside the name of the project, so a screen reader skips it.
  def project_mark(project, size: :normal)
    return letters_mark(project, size:) unless project.logo_version

    side = MARK_SIZES.fetch(size)
    tag.img(src: project_mark_address(project), alt: "", width: side, height: side, loading: "lazy", class: "project-mark project-logo")
  end

  # Colors go as attributes of the drawing, because the content security policy allows no style in the page. alone is for
  # a file of its own, which has none of the styles of the app.
  def letters_mark(project, size: :normal, alone: false)
    side = MARK_SIZES.fetch(size)
    letters = alone ? project.letters[0, LETTERS_ALONE] : project.letters
    square = tag.rect(width: 32, height: 32, rx: 6, fill: ProjectMark::COLORS.fetch(project.color))
    text = tag.text(letters, x: 16, y: 16.5, fill: "#fff", "font-size": LETTER_SIZES.fetch(letters.length, 18), "font-weight": 700,
                             "text-anchor": "middle", "dominant-baseline": "central", "font-family": ("system-ui, sans-serif" if alone))
    tag.svg(safe_join([ square, text ]), viewBox: "0 0 32 32", width: side, height: side, "aria-hidden": true,
                                         class: ("project-mark" unless alone), xmlns: ("http://www.w3.org/2000/svg" if alone))
  end

  def marked_name(project, size: :normal)
    safe_join([ project_mark(project, size:), tag.span(project.name, class: "marked-name") ])
  end

  # The project of a row that is in a list of several.
  def row_project(project)
    link_to marked_name(project), project, class: "row-project", title: project.name
  end

  def project_mark_address(project) = project_mark_path(project, v: project.logo_version || letters_version(project))

  # It changes with anything that the letters draw.
  def letters_version(project) = "#{project.letters}-#{project.color}"
end
