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

    # :reek:UtilityFunction
    def requested_locales
      ISO3166.configuration.locales.map { |locale| locale.match?(/[A-Z]/) ? locale.downcase : locale }
    end

    # :reek:UtilityFunction
    def loaded_locales
      ISO3166.configuration.loaded_locales.map { |locale| locale.match?(/[A-Z]/) ? locale.downcase : locale }
    end
  end
end
