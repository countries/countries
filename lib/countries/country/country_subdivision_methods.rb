# frozen_string_literal: true

module ISO3166
  module CountrySubdivisionMethods
    # @param subdivision_str [String] A subdivision name or code to search for. Search includes translated subdivision names.
    # @return [Subdivision] The first subdivision matching the provided string
    def find_subdivision_by_name(subdivision_str)
      matched_subdivisions = subdivisions.select do |key, value|
        subdivision_str == key || value.match?(subdivision_str)
      end.values

      first_by_type(matched_subdivisions)
    end

    # @param subdivision_str [String] A subdivision name or code to search for. Search includes translated and unofficial subdivision names, and ignores the case, accents, and punctuation of a name.
    # @return [Subdivision, nil] The subdivision `find_subdivision_by_name` finds. Failing that, a subdivision whose name or translated name matches when case and accents are ignored, then one whose unofficial name does. Failing those, the same two steps again with punctuation ignored too. A tie goes to the type that comes first in `subdivision_types`.
    def find_subdivision_by_any_name(subdivision_str)
      find_subdivision_by_name(subdivision_str) ||
        find_subdivision_by_folded_name(subdivision_str, NameFolding.method(:fold)) ||
        find_subdivision_by_folded_name(subdivision_str, NameFolding.method(:fold_punctuation))
    end

    def subdivision_for_string?(subdivision_str)
      subdivisions.transform_values(&:translations)
                  .any? { |key, value| subdivision_str == key || value.values.include?(subdivision_str) }
    end

    #  +true+ if this Country has any Subdivisions.
    def subdivisions?
      !subdivisions.empty?
    end

    # @return [Array<ISO3166::Subdivision>] the list of subdivisions for this Country.
    # :reek:DuplicateMethodCall
    def subdivisions
      @subdivisions ||= if data['subdivisions']
                          ISO3166::Data.create_subdivisions(data['subdivisions'])
                        else
                          ISO3166::Data.subdivisions(alpha2)
                        end
    end

    # @param types [Array<String>] The locale to use for translations.
    # @return [Array<ISO3166::Subdivision>] the list of subdivisions of the given type(s) for this Country.
    def subdivisions_of_types(types)
      subdivisions.select { |_k, value| types.include?(value.type) }
    end

    # @return [Array<String>] the list of subdivision types for this country
    def subdivision_types
      subdivisions.map { |_k, value| value['type'] }.uniq
    end

    # @return [Array<String>] the list of humanized subdivision types for this country. Uses ActiveSupport's `#humanize` if available
    # :reek:DuplicateMethodCall
    def humanized_subdivision_types
      if String.instance_methods.include?(:humanize)
        subdivisions.map { |_k, value| value['type'].humanize.freeze }.uniq
      else
        subdivisions.map { |_k, value| humanize_string(value['type']) }.uniq
      end
    end

    # @param locale [String] The locale to use for translations.
    # @return [Array<Array>] This Country's subdivision pairs of names and codes.
    # :reek:FeatureEnvy
    def subdivision_names_with_codes(locale = :en)
      locale = locale.to_s.downcase.to_sym unless locale.nil?

      subdivisions.map { |key, value| [value.translations[locale] || value.name, key] }
    end

    # @param locale [String] The locale to use for translations.
    # @return [Array<String>] A list of subdivision names for this country.
    # :reek:FeatureEnvy
    def subdivision_names(locale = :en)
      locale = locale.to_s.downcase.to_sym unless locale.nil?

      subdivisions.map { |_k, value| value.translations[locale] || value.name }
    end

    private

    # @return [Subdivision, nil] The subdivision whose type comes first in `subdivision_types`, so "Washington" finds the US state rather than the district.
    def first_by_type(matched_subdivisions)
      matched_subdivisions.min_by { |subdivision| subdivision_types.index(subdivision.type) }
    end

    # @param fold [Method] A {NameFolding} method, which folds both the search term and each name.
    def find_subdivision_by_folded_name(subdivision_str, fold)
      folded_str = fold.call(subdivision_str)
      # A missing name folds to "" too, so a search term that folds to "" would match it.
      return if folded_str.empty?

      first_named(folded_str, fold) { |subdivision| [subdivision.name, *subdivision.translations.values] } ||
        first_named(folded_str, fold) { |subdivision| Array(subdivision.unofficial_names) }
    end

    # @yieldparam subdivision [Subdivision]
    # @yieldreturn [Array<String, nil>] The names of the subdivision to compare with `folded_str`.
    # :reek:NestedIterators
    def first_named(folded_str, fold)
      first_by_type(subdivisions.values.select do |subdivision|
        yield(subdivision).any? { |name| fold.call(name) == folded_str }
      end)
    end

    # :reek:UtilityFunction
    def humanize_string(str)
      (str[0].upcase + str.tr('_', ' ')[1..]).freeze
    end
  end
end
