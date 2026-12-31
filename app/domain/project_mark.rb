# What tells a project apart at a glance while it has no logo: some letters on a color. The owner chooses both, and until
# then they come from its name and its id.
module ProjectMark
  # None of them is one that already means a state, an epic or a problem on the board.
  COLORS = {
    "blue" => "#24478f", "petrol" => "#12545c", "magenta" => "#a3266b", "brick" => "#8a3d12",
    "brown" => "#5c3a1e", "olive" => "#55570f", "slate" => "#3b4a5a", "black" => "#1c1c1c"
  }.freeze
  LETTERS = 2..4
  # How many letters of a name with one word are enough to read it.
  START_OF_A_WORD = 3

  module_function

  # The initials of its words, or the start of its only one.
  def letters_from(name)
    words = name.to_s.scan(/[[:alnum:]]+/)
    return clean(words.map { |word| word[0] }.join) if words.size > 1

    word = words.first.to_s
    clean(word.length > LETTERS.max ? word[0, START_OF_A_WORD] : word)
  end

  def clean(text)
    text.to_s.scan(/[[:alnum:]]/).join.upcase[0, LETTERS.max]
  end

  # Projects created one after the other get different ones.
  def color_for(id)
    COLORS.keys[id.to_i % COLORS.size]
  end
end
