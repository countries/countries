# frozen_string_literal: true

module ISO3166
  module LocalesMethods
    private

    def cache_flush_required?
      return false if locales_match?

      !locales_to_load.empty? || !locales_to_remove.empty?
    end

    # Allocation-free check for the usual case, the same locales in the same order. Anything else goes through the diff.
    def locales_match?
      configuration = ISO3166.configuration
      requested = configuration.locales
      loaded = configuration.loaded_locales
      return false unless requested.size == loaded.size

      index = -1
      requested.all? { |locale| locale.casecmp(loaded[index += 1])&.zero? }
    end

    def locales_to_load
      requested_locales - loaded_locales
    end

    def locales_to_remove
      loaded_locales - requested_locales
    end

    # Builds the new translations aside, then swaps them in: until then lookups read the previous ones,
    # and an error leaves them untouched
    def update_translations(removed_locales, added_locales)
      added_names = added_locales.to_h { |locale| [locale, load_translations(locale)] }
      translations = internal_codes.to_h do |alpha2|
        [alpha2, updated_translations(alpha2, removed_locales, added_names)]
      end

      translations.each do |alpha2, country_translations|
        @cache[alpha2].update('translations' => country_translations,
                              'translated_names' => country_translations.values.freeze)
      end
    end

    def updated_translations(alpha2, removed_locales, added_names)
      translations = @cache[alpha2]['translations'].dup || Translations.new
      removed_locales.each { |locale| translations.delete(locale) }
      added_names.each { |locale, names| translations[locale] = names[alpha2].freeze }
      translations
    end

    def requested_locales
      downcase_locales(ISO3166.configuration.locales)
    end

    def loaded_locales
      downcase_locales(ISO3166.configuration.loaded_locales)
    end

    # :reek:UtilityFunction
    def downcase_locales(locales)
      locales.map { |locale| locale.match?(/[A-Z]/) ? locale.downcase : locale }
    end
  end
end
