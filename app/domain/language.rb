# The languages in which agents can be asked to write a project's titles, descriptions, notes and tasks.
module Language
  NAMES = { "es" => "Spanish", "en" => "English" }.freeze
  DEFAULT = "es"

  # Short words that only one of the two uses, so a text with few of them still leans one way.
  COMMON_WORDS = {
    "es" => %w[el la los las de del que y en un una con por para se es su al lo como pero más],
    "en" => %w[the and of to is in it for with on that be as are this an from was but by]
  }.freeze

  module_function

  def codes = NAMES.keys
  def name_of(code) = NAMES.fetch(code)

  # Each text votes for the language whose words it has more of. A tie, or no text that leans, is the default.
  def most_used(texts)
    winner_of(texts.filter_map { |text| leaning_of(text) }.tally) || DEFAULT
  end

  def leaning_of(text)
    words = text.to_s.downcase.scan(/\p{L}+/)
    winner_of(COMMON_WORDS.transform_values { |common| words.count { |word| common.include?(word) } })
  end

  # The code with the highest count, or nil when none is alone at the top.
  def winner_of(counts)
    first, second = counts.reject { |_code, count| count.zero? }.sort_by { |_code, count| -count }
    first.first unless first.nil? || first.last == second&.last
  end

  private_class_method :leaning_of, :winner_of
end
