require "rails_helper"

RSpec.describe MarkdownHelper, type: :helper do
  def html(text) = Nokogiri::HTML5.fragment(helper.markdown(text))

  it "gives emphasis, lists, code and a line break as written" do
    out = html("**Está lista cuando:**\n- El inicio muestra el pedido\n- Un toque lo copia\n\nUna línea\ny la siguiente con `código`")

    expect(out.at_css("strong").text).to eq("Está lista cuando:")
    expect(out.css("li").map(&:text)).to eq([ "El inicio muestra el pedido", "Un toque lo copia" ])
    expect(out.at_css("br")).to be_present
    expect(out.at_css("code").text).to eq("código")
  end

  it "renders no raw HTML, so a script is never on the page" do
    out = helper.markdown("Antes <script>alert(1)</script> <b onclick=\"x()\">y</b> después")

    expect(out).not_to include("<script", "onclick", "<b")
    expect(out).to include("Antes", "después")
  end

  it "keeps a link only to http(s), with no referrer, and leaves the words of any other" do
    out = html("[web](https://ejemplo.mx/a) [js](javascript:alert(1)) [vb](vbscript:msgbox) [datos](data:text/html,hola) [local](/ajustes)")

    expect(out.css("a").map { |link| [ link.text, link["href"], link["rel"] ] }).to eq([ [ "web", "https://ejemplo.mx/a", "noopener noreferrer" ] ])
    expect(out.text.squish).to eq("web js vb datos local")
  end

  it "turns an image into a link that the owner can choose to open, so the browser fetches nothing (N1)" do
    out = html("![boceto](https://ejemplo.mx/boceto.png) ![otra](data:image/png;base64,AAAA)")

    expect(out.css("img")).to be_empty
    expect(out.css("a").map { |link| [ link.text, link["href"] ] }).to eq([ [ "boceto", "https://ejemplo.mx/boceto.png" ] ])
    expect(out.text.squish).to eq("boceto otra")
  end

  it "keeps the marks of a checklist, so it still says what is done" do
    expect(html("- [x] Copia al carrito\n- [ ] Propina").css("li").map(&:text)).to eq([ "[x] Copia al carrito", "[ ] Propina" ])
  end

  it "gives code blocks no colours, which would come as styles" do
    expect(helper.markdown("```ruby\nputs 1\n```")).to eq("<pre><code>puts 1\n</code></pre>\n")
  end

  it "gives the words without marks for a line with no room for them" do
    expect(helper.markdown_words("**Falta** el caso\n- uno\n- [dos](https://ejemplo.mx)")).to eq("Falta el caso uno dos")
  end

  it "gives those words as written, so the view escapes them only once" do
    words = helper.markdown_words("Pagos & cobros <menores> a 5")

    expect(words).to eq("Pagos & cobros a 5")
    expect(words).not_to be_html_safe
  end

  # Nokogiri refuses the first and Commonmarker the second.
  [ 500, 5_000 ].each do |depth|
    it "shows a text nested #{depth} times whole, escaped and as written" do
      text = "#{">" * depth} <b>uno</b> & dos\ntres"
      out = helper.markdown(text)

      expect(html(text).text).to eq(text)
      expect(out).to be_html_safe
      expect(out).not_to include("<b>")
      expect(helper.markdown_words(text)).to eq(text.squish)
    end
  end

  it "gives the words of many quotes in a row, which are not nested" do
    expect(helper.markdown_words(([ "> uno" ] * 500).join("\n\n---\n\n"))).to eq(([ "uno" ] * 500).join(" "))
  end
end
