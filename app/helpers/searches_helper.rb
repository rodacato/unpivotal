module SearchesHelper
  # How much of a text is shown on each side of the word that was found in it.
  AROUND = 50

  def match_source(match)
    { task: t("searches.story.task"), note: t("searches.story.note"), description: t("searches.story.description"), label: t("searches.story.label") }.fetch(match.source)
  end

  # The piece of the text that holds the word, as it reads and not as it is marked up. A word that only the markup holds,
  # such as the address of a link, is shown in the text as it was written.
  def match_excerpt(match)
    text = %i[task label].include?(match.source) ? match.text : markdown_words(match.text)
    text = match.text unless Search.fold(text).include?(match.word)
    piece(text.squish, match.word)
  end

  private

  def piece(text, word)
    at = Search.fold(text).index(word) or return truncate(text, length: 2 * AROUND)
    before, found, after = text[...at], text[at, word.length], text[(at + word.length)..]
    safe_join([ last_words(before), tag.mark(found), first_words(after) ])
  end

  # Cut between words, unless one alone is longer than the piece.
  def first_words(text)
    text.length <= AROUND ? text : "#{text.first(AROUND).sub(/\s\S*\z/, "")}…"
  end

  def last_words(text)
    text.length <= AROUND ? text : "…#{text.last(AROUND).sub(/\A\S*\s/, "")}"
  end
end
