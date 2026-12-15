require "rails_helper"

# What the owner reads comes from config/locales/es.yml, so it is written once and can be found. This reads every view
# as text: between tags, in the attributes that are read aloud or shown, and in the helpers that print their first
# argument. A drawing (an <svg>) has no words.
RSpec.describe "The text of the views" do
  WORDS = /\p{L}{2,}/
  # The literal attributes that a person reads or hears.
  READ_ATTRIBUTES = /\s(?:aria-label|title|placeholder|alt)="(?!<%)([^"]*)"/
  # A Ruby string given as text to a helper, or to an option that a person reads. A helper's name inside a string or after
  # a # ("submit", form_class: "button_to", "change->x#submit") is not a call.
  READ_ARGUMENTS = /(?:(?<!["#])\b(?:link_to|button_to|story_button|submit|label_tag|pluralize\([^,]+,)\s*\(?|(?:placeholder|"aria-label"|title|label|alt|include_blank):\s*|content_for :title,\s*)"([^"#]*)"/
  # Stimulus data attributes hold "->", whose ">" would end the tag early. No data attribute is read.
  DATA_ATTRIBUTES = /\sdata-[\w-]+="[^"]*"/

  def views = Rails.root.glob("app/views/**/*.erb").reject { |file| file.basename.to_s == "_icons.html.erb" }

  def text_between_tags(source)
    source.gsub(/<%.*?%>/m, " ").gsub(%r{<svg.*?</svg>}m, " ").gsub(DATA_ATTRIBUTES, " ").gsub(/<[^>]*>/m, " ").scan(/[^\s][^<>]*/).map(&:strip)
  end

  def code(source) = source.scan(/<%=?(.*?)%>/m).flatten.join("\n").gsub(/^\s*#.*$/, "")

  it "has no words outside t(), between tags, in read attributes or in the text given to helpers" do
    written = views.flat_map do |file|
      source = file.read
      found = text_between_tags(source).grep(WORDS) + source.scan(READ_ATTRIBUTES).flatten.grep(WORDS) + code(source).scan(READ_ARGUMENTS).flatten.grep(WORDS)
      found.map { |text| "#{file.relative_path_from(Rails.root)}: #{text}" }
    end

    expect(written).to be_empty, "Move these to config/locales/es.yml:\n#{written.join("\n")}"
  end
end
