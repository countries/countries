# frozen_string_literal: true

module ISO3166
  module CountryFinderMethods
    FIND_BY_REGEX = /^find_(all_)?(country_|countries_)?by_(.+)/
    SEARCH_TERM_FILTER_REGEX = /\(|\)|\[\]|,/
    ANY_NAME_ATTRIBUTES = %w[iso_long_name iso_short_name unofficial_names translated_names].freeze

    # :reek:FeatureEnvy
    def search(query)
      query = query.to_s unless query.nil?
      query = query.upcase if query&.match?(/[a-z]/)

      country = new(query)
      country&.valid? ? country : nil
    end

    def [](query)
      search(query)
    end

    def find_all_by(attribute, val)
      attributes, lookup_value = parse_attributes(attribute, val)
      found = select_by_value(attributes) { |value| lookup_value === cached(value) { parse_value(value) } }
      return found unless found.empty? && attribute.to_s == 'any_name' && lookup_value.is_a?(String)

      folded_value = NameFolding.fold_punctuation(val)
      # A name of only punctuation folds to "" too, so a search term that folds to "" would match it.
      return found if folded_value.empty?

      select_by_value(attributes) { |value| folded_value == cached_punctuation_fold(value) }
    end

    # :reek:FeatureEnvy
    def method_missing(method_name, *arguments)
      matches = method_name.to_s.match(FIND_BY_REGEX)
      super unless matches
      return_all = matches[1]
      method = matches[3]

      countries = find_by(method, arguments[0], matches[2])
      return_all ? countries : countries.last
    end

    # :reek:BooleanParameter
    def respond_to_missing?(method_name, include_private = false)
      matches = method_name.to_s.match(FIND_BY_REGEX)
      return super unless matches && matches[3]

      searchable_attribute?(matches[3].to_sym)
    end

    protected

    # :reek:ControlParameter
    def find_by(attribute, value, obj = nil)
      find_all_by(attribute.downcase, value).map do |country|
        obj ? new(country.last) : country
      end
    end

    # :reek:NestedIterators
    # :reek:FeatureEnvy
    def select_by_value(attributes, &)
      ISO3166::Data.cache.select do |_k, value|
        attributes.any? do |attr|
          attr_value = value[attr]
          attr_value = new(value).send(attr) if attr_value.nil?
          match_attribute_value?(attr_value, &)
        end
      end
    end

    # :reek:UtilityFunction
    def match_attribute_value?(attr_value)
      return false if attr_value.nil?
      return yield(attr_value) unless attr_value.is_a?(Array)

      attr_value.any? { |item| !item.nil? && yield(item) }
    end

    # Caches the way `cached` does, so pass it a value from the data, never a search term.
    def cached_punctuation_fold(value)
      @_punctuation_folds_cache ||= {}
      @_punctuation_folds_cache[value] ||= NameFolding.fold_punctuation(value)
    end

    def parse_attributes(attribute, val)
      raise "Invalid attribute name '#{attribute}'" unless searchable_attribute?(attribute.to_sym)

      attribute = attribute.to_s
      attributes = attribute == 'any_name' ? ANY_NAME_ATTRIBUTES : [attribute]

      [attributes, parse_value(val)]
    end

    # :reek:ManualDispatch
    # :reek:FeatureEnvy
    def parse_value(value)
      value = value.gsub(SEARCH_TERM_FILTER_REGEX, '').freeze if value.respond_to?(:gsub)
      strip_accents(value)
    end

    def searchable_attribute?(attribute)
      return true if attribute == :any_name
      return false if UNSEARCHABLE_METHODS.include?(attribute) || !method_defined?(attribute)

      # Methods inherited from Object, such as +freeze+ or +object_id+, are not country attributes
      !Object.ancestors.include?(instance_method(attribute).owner)
    end
  end
end
