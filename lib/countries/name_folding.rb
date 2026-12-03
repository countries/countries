# frozen_string_literal: true

require 'unaccent'

module ISO3166
  # The forms in which the finders compare a search term with a name.
  module NameFolding
    # POSIX classes, unlike `\p{P}`, don't raise on a search term with non-ASCII characters in another ASCII-compatible encoding, such as BINARY.
    PUNCTUATION_AND_SPACES_REGEX = /[[:punct:][:space:]]+/

    module_function

    # @param name [#to_s] A name or a search term.
    # @return [String] The name without accents, in lower case.
    def fold(name)
      Unaccent.unaccent(name.to_s).downcase
    end

    # @param name [#to_s] A name or a search term.
    # @return [String] The name as {fold} gives it, with each run of punctuation and spaces read as one space, and none left at either end, so "Côte d’Ivoire" and "cote d'ivoire" compare equal.
    def fold_punctuation(name)
      fold(name).gsub(PUNCTUATION_AND_SPACES_REGEX, ' ').strip
    end
  end
  private_constant :NameFolding
end
