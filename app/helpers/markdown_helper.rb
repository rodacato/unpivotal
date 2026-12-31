# Descriptions and notes are written in markdown. What comes out follows the Privacy rules of docs/SPEC.md: no raw HTML,
# no image that the browser would fetch, and links only to http(s).
module MarkdownHelper
  OPTIONS = {
    render: { unsafe: false, hardbreaks: true },
    # A task list would become checkboxes that the page drops; as text, "[x]" still says what is done.
    extension: { autolink: true, strikethrough: true, table: true, tagfilter: true, tasklist: false }
  }.freeze
  TAGS = %w[p br strong em del code pre blockquote ul ol li a h1 h2 h3 h4 h5 h6 hr table thead tbody tr th td].freeze

  # Commonmarker and Nokogiri each refuse a text nested past their own limit, and Nokogiri says it with an ArgumentError.
  TOO_NESTED = [ Commonmarker::NestingDepthExceededError, ArgumentError ].freeze

  def markdown(text)
    formatted(text)
  rescue *TOO_NESTED
    as_written(text)
  end

  # The words of a text written in markdown, without its marks, for a line that has no room for them. Plain text, so the
  # view escapes it once. The closing tags stay, because without them each quote would nest in the one before.
  def markdown_words(text)
    CGI.unescapeHTML(strip_tags(markdown(text).gsub(%r{<br\s*/?>|</(?:p|li|h\d|tr|pre|blockquote)>}, '\0 '))).squish
  end

  private

  def formatted(text)
    fragment = Nokogiri::HTML5.fragment(Commonmarker.to_html(text.to_s, options: OPTIONS, plugins: { syntax_highlighter: nil }))
    fragment.css("img").each { |image| image.replace(image_as_link(image)) }
    fragment.css("a").each { |link| keep_link(link) }
    sanitize(fragment.to_html, tags: TAGS, attributes: %w[href rel])
  end

  def as_written(text) = simple_format(html_escape(text), {}, sanitize: false)

  def keep_link(link)
    return link.replace(link.children) unless web_address?(link["href"])

    link["rel"] = "noopener noreferrer"
  end

  # An image would be a request to wherever it is. It becomes a link that the owner can choose to open.
  def image_as_link(image)
    words = image["alt"].presence || image["src"].to_s
    return Nokogiri::XML::Text.new(words, image.document) unless web_address?(image["src"])

    Nokogiri::XML::Node.new("a", image.document).tap do |link|
      link["href"] = image["src"]
      link["rel"] = "noopener noreferrer"
      link.content = words
    end
  end

  def web_address?(address)
    %w[http https].include?(URI.parse(address.to_s).scheme&.downcase)
  rescue URI::InvalidURIError
    false
  end
end
