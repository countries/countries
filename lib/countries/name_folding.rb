# frozen_string_literal: true

require 'unaccent'

module ISO3166
  # The form in which the finders compare a search term with a name.
  module NameFolding
    module_function

    # @param name [#to_s] A name or a search term.
    # @return [String] The name without accents, in lower case.
    def fold(name)
      Unaccent.unaccent(name.to_s).downcase
    end
  end
  private_constant :NameFolding
end
