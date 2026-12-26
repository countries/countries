# frozen_string_literal: true

module ISO3166
  # Builds the stored form of the data given to ISO3166::Data.register.
  module RegistrationMethods
    private

    def registered_entry(data)
      entry = deep_stringify_keys(data.except('translations', :translations))
      translations = (data['translations'] || data[:translations] || {}).transform_keys(&:to_sym)
      entry['translations'] = Translations.new.merge(translations)
      entry
    end

    def deep_stringify_keys(data)
      data.transform_keys!(&:to_s)
      data.transform_values! { |value| value.is_a?(Hash) ? deep_stringify_keys(value) : value }

      data
    end
  end
end
